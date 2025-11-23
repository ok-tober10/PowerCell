;; title: PowerCell
;; version: 1.0.0
;; summary: Tokenizes battery lifecycle data for environmental derivatives
;; description: Tracks manufacturing origin, usage data, and recycling metrics on-chain
;;              to enable environmental derivatives trading and carbon credit calculations

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-data (err u105))

;; Battery lifecycle status
(define-constant status-manufactured u1)
(define-constant status-deployed u2)
(define-constant status-in-use u3)
(define-constant status-retired u4)
(define-constant status-recycling u5)
(define-constant status-recycled u6)

;; data vars
(define-data-var battery-counter uint u0)
(define-data-var recycling-reward-rate uint u100) ;; Base reward rate for recycling

;; data maps

;; Core battery data structure
(define-map batteries
  { battery-id: uint }
  {
    manufacturer: principal,
    manufacture-date: uint,
    manufacture-location: (string-ascii 100),
    chemistry-type: (string-ascii 50),
    capacity-kwh: uint,
    status: uint,
    owner: principal,
    carbon-footprint: uint, ;; CO2 equivalent in grams
    created-at: uint
  }
)

;; Battery usage and performance data
(define-map battery-metrics
  { battery-id: uint }
  {
    total-cycles: uint,
    current-health: uint, ;; Percentage (0-100)
    energy-delivered: uint, ;; Total kWh delivered
    last-updated: uint,
    deployment-date: uint
  }
)

;; Recycling data and environmental impact
(define-map recycling-data
  { battery-id: uint }
  {
    recycling-facility: principal,
    recycling-date: uint,
    materials-recovered: (list 10 { material: (string-ascii 20), percentage: uint }),
    environmental-credit: uint, ;; Carbon credits earned
    recycling-location: (string-ascii 100)
  }
)

;; Track environmental derivatives
(define-map carbon-credits
  { owner: principal }
  { total-credits: uint }
)

;; Authorized manufacturers
(define-map authorized-manufacturers
  { manufacturer: principal }
  { authorized: bool, name: (string-ascii 100) }
)

;; Authorized recyclers
(define-map authorized-recyclers
  { recycler: principal }
  { authorized: bool, name: (string-ascii 100) }
)

;; public functions

;; Register a new battery (manufacturer only)
(define-public (register-battery
    (manufacture-location (string-ascii 100))
    (chemistry-type (string-ascii 50))
    (capacity-kwh uint)
    (carbon-footprint uint))
  (let
    (
      (battery-id (+ (var-get battery-counter) u1))
      (caller tx-sender)
    )
    ;; Check if caller is authorized manufacturer
    (asserts! (is-authorized-manufacturer caller) err-unauthorized)
    (asserts! (> capacity-kwh u0) err-invalid-data)

    ;; Create battery record
    (map-set batteries
      { battery-id: battery-id }
      {
        manufacturer: caller,
        manufacture-date: stacks-block-height,
        manufacture-location: manufacture-location,
        chemistry-type: chemistry-type,
        capacity-kwh: capacity-kwh,
        status: status-manufactured,
        owner: caller,
        carbon-footprint: carbon-footprint,
        created-at: stacks-block-height
      }
    )

    ;; Initialize metrics
    (map-set battery-metrics
      { battery-id: battery-id }
      {
        total-cycles: u0,
        current-health: u100,
        energy-delivered: u0,
        last-updated: stacks-block-height,
        deployment-date: u0
      }
    )

    ;; Increment counter
    (var-set battery-counter battery-id)
    (ok battery-id)
  )
)

;; Deploy battery to field (change ownership)
(define-public (deploy-battery (battery-id uint) (new-owner principal))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only current owner can deploy
    (asserts! (is-eq caller (get owner battery)) err-unauthorized)
    (asserts! (is-eq (get status battery) status-manufactured) err-invalid-status)

    ;; Update battery status and owner
    (map-set batteries
      { battery-id: battery-id }
      (merge battery {
        status: status-deployed,
        owner: new-owner
      })
    )

    ;; Update deployment date
    (map-set battery-metrics
      { battery-id: battery-id }
      (merge (unwrap! (map-get? battery-metrics { battery-id: battery-id }) err-not-found)
        { deployment-date: stacks-block-height })
    )

    (ok true)
  )
)

;; Update battery usage metrics
(define-public (update-metrics
    (battery-id uint)
    (cycles uint)
    (health uint)
    (energy-delivered uint))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) err-not-found))
      (metrics (unwrap! (map-get? battery-metrics { battery-id: battery-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only owner can update metrics
    (asserts! (is-eq caller (get owner battery)) err-unauthorized)
    (asserts! (<= health u100) err-invalid-data)

    ;; Update metrics
    (map-set battery-metrics
      { battery-id: battery-id }
      {
        total-cycles: cycles,
        current-health: health,
        energy-delivered: energy-delivered,
        last-updated: stacks-block-height,
        deployment-date: (get deployment-date metrics)
      }
    )

    ;; Update battery status based on health
    (if (> health u20)
      (map-set batteries
        { battery-id: battery-id }
        (merge battery { status: status-in-use })
      )
      (map-set batteries
        { battery-id: battery-id }
        (merge battery { status: status-retired })
      )
    )

    (ok true)
  )
)

;; Submit battery for recycling
(define-public (submit-for-recycling (battery-id uint) (recycler principal))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only owner can submit for recycling
    (asserts! (is-eq caller (get owner battery)) err-unauthorized)
    ;; Check recycler is authorized
    (asserts! (is-authorized-recycler recycler) err-unauthorized)

    ;; Update status and transfer to recycler
    (map-set batteries
      { battery-id: battery-id }
      (merge battery {
        status: status-recycling,
        owner: recycler
      })
    )

    (ok true)
  )
)

;; Complete recycling and issue environmental credits
(define-public (complete-recycling
    (battery-id uint)
    (recycling-location (string-ascii 100))
    (materials-recovered (list 10 { material: (string-ascii 20), percentage: uint })))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) err-not-found))
      (metrics (unwrap! (map-get? battery-metrics { battery-id: battery-id }) err-not-found))
      (caller tx-sender)
      (original-owner (get manufacturer battery))
      ;; Calculate environmental credits based on capacity and recovery rate
      (recovery-rate (fold + (map get-percentage materials-recovered) u0))
      (environmental-credit (/ (* (get capacity-kwh battery) recovery-rate) u100))
    )
    ;; Only recycler can complete
    (asserts! (is-eq caller (get owner battery)) err-unauthorized)
    (asserts! (is-authorized-recycler caller) err-unauthorized)
    (asserts! (is-eq (get status battery) status-recycling) err-invalid-status)

    ;; Record recycling data
    (map-set recycling-data
      { battery-id: battery-id }
      {
        recycling-facility: caller,
        recycling-date: stacks-block-height,
        materials-recovered: materials-recovered,
        environmental-credit: environmental-credit,
        recycling-location: recycling-location
      }
    )

    ;; Update battery status
    (map-set batteries
      { battery-id: battery-id }
      (merge battery { status: status-recycled })
    )

    ;; Award carbon credits to manufacturer
    (let
      (
        (current-credits (default-to { total-credits: u0 }
          (map-get? carbon-credits { owner: original-owner })))
      )
      (map-set carbon-credits
        { owner: original-owner }
        { total-credits: (+ (get total-credits current-credits) environmental-credit) }
      )
    )

    (ok environmental-credit)
  )
)

;; Award carbon credits
(define-public (award-carbon-credits (recipient principal) (credits uint))
  (let
    (
      (current-credits (default-to { total-credits: u0 }
        (map-get? carbon-credits { owner: recipient })))
    )
    (map-set carbon-credits
      { owner: recipient }
      { total-credits: (+ (get total-credits current-credits) credits) }
    )
    (ok true)
  )
)

;; Admin: Authorize manufacturer
(define-public (authorize-manufacturer (manufacturer principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-manufacturers
      { manufacturer: manufacturer }
      { authorized: true, name: name }
    )
    (ok true)
  )
)

;; Admin: Authorize recycler
(define-public (authorize-recycler (recycler principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-recyclers
      { recycler: recycler }
      { authorized: true, name: name }
    )
    (ok true)
  )
)

;; Admin: Update recycling reward rate
(define-public (set-recycling-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set recycling-reward-rate new-rate)
    (ok true)
  )
)

;; read only functions

;; Get battery details
(define-read-only (get-battery (battery-id uint))
  (map-get? batteries { battery-id: battery-id })
)

;; Get battery metrics
(define-read-only (get-battery-metrics (battery-id uint))
  (map-get? battery-metrics { battery-id: battery-id })
)

;; Get recycling data
(define-read-only (get-recycling-data (battery-id uint))
  (map-get? recycling-data { battery-id: battery-id })
)

;; Get carbon credits for an owner
(define-read-only (get-carbon-credits (owner principal))
  (default-to { total-credits: u0 }
    (map-get? carbon-credits { owner: owner }))
)

;; Get total batteries registered
(define-read-only (get-battery-count)
  (ok (var-get battery-counter))
)

;; Get current recycling reward rate
(define-read-only (get-recycling-reward-rate)
  (ok (var-get recycling-reward-rate))
)

;; Check if manufacturer is authorized
(define-read-only (is-authorized-manufacturer (manufacturer principal))
  (default-to false
    (get authorized (map-get? authorized-manufacturers { manufacturer: manufacturer })))
)

;; Check if recycler is authorized
(define-read-only (is-authorized-recycler (recycler principal))
  (default-to false
    (get authorized (map-get? authorized-recyclers { recycler: recycler })))
)

;; Get battery lifecycle summary
(define-read-only (get-lifecycle-summary (battery-id uint))
  (let
    (
      (battery (map-get? batteries { battery-id: battery-id }))
      (metrics (map-get? battery-metrics { battery-id: battery-id }))
      (recycling (map-get? recycling-data { battery-id: battery-id }))
    )
    (ok {
      battery-data: battery,
      performance-metrics: metrics,
      recycling-info: recycling
    })
  )
)

;; private functions

;; Helper to extract percentage from material recovery data
(define-private (get-percentage (material-data { material: (string-ascii 20), percentage: uint }))
  (get percentage material-data)
)
