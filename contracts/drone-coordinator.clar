;; Drone Coordinator Smart Contract
;; Manages autonomous drone fleet operations, job assignments, and safety compliance
;; version: 1.0
;; summary: Decentralized autonomous drone service coordination with safety and optimization
;; description: Enables drone fleet registration, service requests, route optimization, and safety compliance

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_INVALID_DRONE (err u401))
(define-constant ERR_DRONE_UNAVAILABLE (err u402))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u403))
(define-constant ERR_INVALID_SERVICE_REQUEST (err u404))
(define-constant ERR_NO_FLY_ZONE (err u405))
(define-constant ERR_WEATHER_CONDITIONS (err u406))
(define-constant ERR_SAFETY_VIOLATION (err u407))
(define-constant ERR_INVALID_ROUTE (err u408))
(define-constant ERR_SERVICE_NOT_FOUND (err u409))
(define-constant ERR_INCIDENT_REPORTED (err u410))

;; Service and Safety Constants
(define-constant MIN_FLIGHT_ALTITUDE u100) ;; feet
(define-constant MAX_FLIGHT_ALTITUDE u400) ;; feet (below commercial airspace)
(define-constant BASE_SERVICE_FEE u1000)
(define-constant DELIVERY_RATE_PER_MILE u500)
(define-constant SURVEILLANCE_RATE_PER_HOUR u2000)
(define-constant INSPECTION_BASE_RATE u5000)
(define-constant EMERGENCY_SURCHARGE_MULTIPLIER u3)
(define-constant MAX_WEATHER_WIND_SPEED u25) ;; mph

;; Service Status Constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ASSIGNED u1)
(define-constant STATUS_IN_PROGRESS u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_CANCELLED u4)
(define-constant STATUS_EMERGENCY u5)

;; Drone Status Constants
(define-constant DRONE_AVAILABLE u0)
(define-constant DRONE_ACTIVE u1)
(define-constant DRONE_MAINTENANCE u2)
(define-constant DRONE_EMERGENCY u3)
(define-constant DRONE_OFFLINE u4)

;; Data Variables
(define-data-var drone-counter uint u0)
(define-data-var service-counter uint u0)
(define-data-var incident-counter uint u0)
(define-data-var total-flights-completed uint u0)
(define-data-var total-distance-flown uint u0)
(define-data-var platform-revenue uint u0)

;; Data Maps

;; Drone fleet registration and specifications
(define-map drone-fleet
  uint
  {
    operator: principal,
    drone-id: (string-ascii 32),
    model: (string-ascii 64),
    max-payload: uint, ;; in grams
    flight-time: uint, ;; minutes on single charge
    max-speed: uint, ;; mph
    camera-quality: (string-ascii 16), ;; 4K, 1080p, etc.
    sensors: (string-ascii 128),
    current-location-lat: int,
    current-location-lon: int,
    battery-level: uint, ;; percentage
    status: uint,
    total-flights: uint,
    total-flight-time: uint,
    safety-rating: uint,
    last-maintenance: uint,
    registration-date: uint
  }
)

;; Service requests from customers
(define-map service-requests
  uint
  {
    customer: principal,
    service-type: (string-ascii 16), ;; delivery, surveillance, inspection
    pickup-lat: int,
    pickup-lon: int,
    destination-lat: int,
    destination-lon: int,
    payload-weight: uint, ;; grams
    urgency-level: uint, ;; 1-5, 5 being emergency
    estimated-distance: uint, ;; miles
    estimated-duration: uint, ;; minutes
    service-fee: uint,
    special-requirements: (string-ascii 128),
    requested-at: uint,
    deadline: uint,
    status: uint,
    assigned-drone: (optional uint)
  }
)

;; Active job assignments
(define-map job-assignments
  { service-id: uint, drone-id: uint }
  {
    assigned-at: uint,
    estimated-completion: uint,
    route-checkpoints: (list 10 { lat: int, lon: int }),
    current-checkpoint: uint,
    progress-percentage: uint,
    verification-photos: (list 5 (string-ascii 64)), ;; IPFS hashes
    sensor-data: (string-ascii 256),
    completion-proof: (optional (buff 32))
  }
)

;; No-fly zones and restricted areas
(define-map no-fly-zones
  uint
  {
    zone-name: (string-ascii 64),
    center-lat: int,
    center-lon: int,
    radius: uint, ;; meters
    altitude-restriction: uint, ;; feet
    restriction-type: (string-ascii 32), ;; permanent, temporary, emergency
    active-from: uint,
    active-until: uint,
    authority: (string-ascii 64), ;; FAA, local, etc.
    violation-penalty: uint
  }
)

;; Weather conditions and flight clearance
(define-map weather-conditions
  { lat: int, lon: int }
  {
    temperature: int, ;; fahrenheit
    wind-speed: uint, ;; mph
    wind-direction: uint, ;; degrees
    visibility: uint, ;; miles
    precipitation: uint, ;; percentage
    cloud-cover: uint, ;; percentage
    flight-clearance: bool,
    last-updated: uint,
    weather-source: (string-ascii 32)
  }
)

;; Safety incidents and emergency reports
(define-map safety-incidents
  uint
  {
    drone-id: uint,
    incident-type: (string-ascii 32), ;; crash, malfunction, near-miss, etc.
    location-lat: int,
    location-lon: int,
    description: (string-ascii 256),
    severity-level: uint, ;; 1-5
    reported-by: principal,
    reported-at: uint,
    investigation-status: (string-ascii 16),
    resolution: (optional (string-ascii 128))
  }
)

;; Fleet operator statistics
(define-map fleet-operators
  principal
  {
    operator-name: (string-ascii 64),
    drones-owned: uint,
    total-flights: uint,
    successful-deliveries: uint,
    safety-violations: uint,
    average-rating: uint,
    total-earnings: uint,
    certification-level: (string-ascii 16),
    insurance-coverage: uint,
    member-since: uint
  }
)

;; Route optimization and tracking
(define-map flight-routes
  uint
  {
    service-id: uint,
    drone-id: uint,
    planned-route: (list 20 { lat: int, lon: int, altitude: uint }),
    actual-route: (list 20 { lat: int, lon: int, altitude: uint, timestamp: uint }),
    total-distance: uint,
    flight-duration: uint,
    fuel-efficiency: uint,
    obstacles-avoided: uint,
    weather-adjustments: uint
  }
)

;; Customer ratings and feedback
(define-map service-ratings
  uint
  {
    service-id: uint,
    customer: principal,
    drone-operator: principal,
    overall-rating: uint, ;; 1-5 stars
    timeliness-rating: uint,
    safety-rating: uint,
    communication-rating: uint,
    feedback-text: (string-ascii 256),
    would-recommend: bool,
    rating-date: uint
  }
)

;; Public Functions

;; Register drone in fleet
(define-public (register-drone (drone-id (string-ascii 32)) (model (string-ascii 64)) (max-payload uint)
                               (flight-time uint) (max-speed uint) (sensors (string-ascii 128)))
  (let (
    (fleet-id (+ (var-get drone-counter) u1))
    (current-block block-height)
  )
    (asserts! (> max-payload u0) ERR_INVALID_DRONE)
    (asserts! (> flight-time u0) ERR_INVALID_DRONE)
    (asserts! (> max-speed u0) ERR_INVALID_DRONE)
    
    ;; Create drone entry
    (map-set drone-fleet fleet-id {
      operator: tx-sender,
      drone-id: drone-id,
      model: model,
      max-payload: max-payload,
      flight-time: flight-time,
      max-speed: max-speed,
      camera-quality: "1080p",
      sensors: sensors,
      current-location-lat: 0,
      current-location-lon: 0,
      battery-level: u100,
      status: DRONE_AVAILABLE,
      total-flights: u0,
      total-flight-time: u0,
      safety-rating: u1000,
      last-maintenance: current-block,
      registration-date: current-block
    })
    
    ;; Update operator stats
    (update-operator-stats tx-sender u1 u0 u0 u0)
    
    ;; Update counter
    (var-set drone-counter fleet-id)
    
    (ok fleet-id)
  )
)

;; Request drone service
(define-public (request-service (service-type (string-ascii 16)) (pickup-lat int) (pickup-lon int)
                               (dest-lat int) (dest-lon int) (payload-weight uint) (urgency-level uint)
                               (special-requirements (string-ascii 128)) (deadline uint))
  (let (
    (service-id (+ (var-get service-counter) u1))
    (distance (calculate-distance pickup-lat pickup-lon dest-lat dest-lon))
    (service-fee (calculate-service-fee service-type distance urgency-level payload-weight))
    (current-block block-height)
  )
    (asserts! (> distance u0) ERR_INVALID_SERVICE_REQUEST)
    (asserts! (<= urgency-level u5) ERR_INVALID_SERVICE_REQUEST)
    (asserts! (>= (stx-get-balance tx-sender) service-fee) ERR_INSUFFICIENT_PAYMENT)
    (asserts! (> deadline current-block) ERR_INVALID_SERVICE_REQUEST)
    
    ;; Check no-fly zones
    (asserts! (not (is-in-no-fly-zone pickup-lat pickup-lon)) ERR_NO_FLY_ZONE)
    (asserts! (not (is-in-no-fly-zone dest-lat dest-lon)) ERR_NO_FLY_ZONE)
    
    ;; Transfer service fee to contract
    (try! (stx-transfer? service-fee tx-sender (as-contract tx-sender)))
    
    ;; Create service request
    (map-set service-requests service-id {
      customer: tx-sender,
      service-type: service-type,
      pickup-lat: pickup-lat,
      pickup-lon: pickup-lon,
      destination-lat: dest-lat,
      destination-lon: dest-lon,
      payload-weight: payload-weight,
      urgency-level: urgency-level,
      estimated-distance: distance,
      estimated-duration: (/ distance u30), ;; assume 30 mph average speed
      service-fee: service-fee,
      special-requirements: special-requirements,
      requested-at: current-block,
      deadline: deadline,
      status: STATUS_PENDING,
      assigned-drone: none
    })
    
    ;; Update counters
    (var-set service-counter service-id)
    (var-set platform-revenue (+ (var-get platform-revenue) service-fee))
    
    (ok service-id)
  )
)

;; Assign job to drone
(define-public (assign-job (service-id uint) (drone-id uint))
  (let (
    (service (unwrap! (map-get? service-requests service-id) ERR_SERVICE_NOT_FOUND))
    (drone (unwrap! (map-get? drone-fleet drone-id) ERR_INVALID_DRONE))
  )
    (asserts! (is-eq (get operator drone) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status service) STATUS_PENDING) ERR_INVALID_SERVICE_REQUEST)
    (asserts! (is-eq (get status drone) DRONE_AVAILABLE) ERR_DRONE_UNAVAILABLE)
    (asserts! (>= (get max-payload drone) (get payload-weight service)) ERR_INVALID_DRONE)
    (asserts! (>= (get battery-level drone) u30) ERR_DRONE_UNAVAILABLE) ;; minimum 30% battery
    
    ;; Check weather conditions
    (asserts! (check-weather-clearance (get pickup-lat service) (get pickup-lon service)) ERR_WEATHER_CONDITIONS)
    
    ;; Update service assignment
    (map-set service-requests service-id (merge service {
      status: STATUS_ASSIGNED,
      assigned-drone: (some drone-id)
    }))
    
    ;; Update drone status
    (map-set drone-fleet drone-id (merge drone {
      status: DRONE_ACTIVE
    }))
    
    ;; Create job assignment
    (map-set job-assignments { service-id: service-id, drone-id: drone-id } {
      assigned-at: block-height,
      estimated-completion: (+ block-height (get estimated-duration service)),
      route-checkpoints: (list { lat: (get pickup-lat service), lon: (get pickup-lon service) }
                               { lat: (get destination-lat service), lon: (get destination-lon service) }),
      current-checkpoint: u0,
      progress-percentage: u0,
      verification-photos: (list),
      sensor-data: "",
      completion-proof: none
    })
    
    (ok true)
  )
)

;; Update drone status and location
(define-public (update-drone-status (drone-id uint) (lat int) (lon int) (battery-level uint) (status uint))
  (let (
    (drone (unwrap! (map-get? drone-fleet drone-id) ERR_INVALID_DRONE))
  )
    (asserts! (is-eq (get operator drone) tx-sender) ERR_UNAUTHORIZED)
    
    ;; Update drone information
    (map-set drone-fleet drone-id (merge drone {
      current-location-lat: lat,
      current-location-lon: lon,
      battery-level: battery-level,
      status: status
    }))
    
    (ok true)
  )
)

;; Complete service delivery
(define-public (complete-service (service-id uint) (completion-proof (buff 32)))
  (let (
    (service (unwrap! (map-get? service-requests service-id) ERR_SERVICE_NOT_FOUND))
    (drone-id (unwrap! (get assigned-drone service) ERR_INVALID_DRONE))
    (drone (unwrap! (map-get? drone-fleet drone-id) ERR_INVALID_DRONE))
  )
    (asserts! (is-eq (get operator drone) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status service) STATUS_ASSIGNED) ERR_INVALID_SERVICE_REQUEST)
    
    ;; Update service status
    (map-set service-requests service-id (merge service {
      status: STATUS_COMPLETED
    }))
    
    ;; Update drone status back to available
    (map-set drone-fleet drone-id (merge drone {
      status: DRONE_AVAILABLE,
      total-flights: (+ (get total-flights drone) u1)
    }))
    
    ;; Process payment to drone operator (90% to operator, 10% platform fee)
    (let ((service-fee (get service-fee service)))
      (let ((operator-payment (/ (* service-fee u90) u100)))
        (try! (as-contract (stx-transfer? operator-payment tx-sender (get operator drone))))
        (var-set platform-revenue (+ (var-get platform-revenue) (- service-fee operator-payment)))
      )
    )
    
    ;; Update statistics
    (update-operator-stats (get operator drone) u0 u1 u0 u0)
    (var-set total-flights-completed (+ (var-get total-flights-completed) u1))
    (var-set total-distance-flown (+ (var-get total-distance-flown) (get estimated-distance service)))
    
    (ok true)
  )
)

;; Report safety incident
(define-public (report-incident (drone-id uint) (incident-type (string-ascii 32)) (lat int) (lon int)
                               (description (string-ascii 256)) (severity uint))
  (let (
    (incident-id (+ (var-get incident-counter) u1))
    (current-block block-height)
  )
    (asserts! (<= severity u5) ERR_SAFETY_VIOLATION)
    
    ;; Create incident report
    (map-set safety-incidents incident-id {
      drone-id: drone-id,
      incident-type: incident-type,
      location-lat: lat,
      location-lon: lon,
      description: description,
      severity-level: severity,
      reported-by: tx-sender,
      reported-at: current-block,
      investigation-status: "pending",
      resolution: none
    })
    
    ;; If severe incident, ground the drone
    (if (>= severity u4)
      (let ((drone (unwrap! (map-get? drone-fleet drone-id) ERR_INVALID_DRONE)))
        (map-set drone-fleet drone-id (merge drone {
          status: DRONE_EMERGENCY
        }))
      )
      true
    )
    
    ;; Update counter
    (var-set incident-counter incident-id)
    
    (ok incident-id)
  )
)

;; Private Functions

;; Calculate distance between two points (simplified)
(define-private (calculate-distance (lat1 int) (lon1 int) (lat2 int) (lon2 int))
  ;; Simplified distance calculation - in production would use proper haversine formula
  (let (
    (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
    (lon-diff (if (> lon1 lon2) (- lon1 lon2) (- lon2 lon1)))
  )
    ;; Convert to uint and return distance in miles
    (if (>= (+ (/ lat-diff 1000) (/ lon-diff 1000)) 0)
        (to-uint (+ (/ lat-diff 1000) (/ lon-diff 1000)))
        u1) ;; minimum distance
  )
)

;; Calculate service fee based on type, distance, urgency
(define-private (calculate-service-fee (service-type (string-ascii 16)) (distance uint) (urgency uint) (weight uint))
  (let (
    (base-fee (if (is-eq service-type "delivery") (* distance DELIVERY_RATE_PER_MILE)
                  (if (is-eq service-type "surveillance") SURVEILLANCE_RATE_PER_HOUR
                      INSPECTION_BASE_RATE)))
    (urgency-multiplier (if (>= urgency u4) EMERGENCY_SURCHARGE_MULTIPLIER u1))
    (weight-surcharge (if (> weight u1000) (/ weight u100) u0)) ;; extra charge for heavy items
  )
    (+ BASE_SERVICE_FEE (* base-fee urgency-multiplier) weight-surcharge)
  )
)

;; Check if location is in no-fly zone
(define-private (is-in-no-fly-zone (lat int) (lon int))
  ;; Simplified check - in production would check against all registered no-fly zones
  false
)

;; Check weather conditions for flight clearance
(define-private (check-weather-clearance (lat int) (lon int))
  ;; Simplified weather check - in production would integrate with weather APIs
  true
)

;; Update fleet operator statistics
(define-private (update-operator-stats (operator principal) (drones uint) (flights uint) (violations uint) (earnings uint))
  (let (
    (current-stats (default-to 
      { operator-name: "", drones-owned: u0, total-flights: u0, successful-deliveries: u0,
        safety-violations: u0, average-rating: u1000, total-earnings: u0,
        certification-level: "basic", insurance-coverage: u0, member-since: block-height }
      (map-get? fleet-operators operator)
    ))
  )
    (map-set fleet-operators operator {
      operator-name: (get operator-name current-stats),
      drones-owned: (+ (get drones-owned current-stats) drones),
      total-flights: (+ (get total-flights current-stats) flights),
      successful-deliveries: (+ (get successful-deliveries current-stats) flights),
      safety-violations: (+ (get safety-violations current-stats) violations),
      average-rating: (get average-rating current-stats),
      total-earnings: (+ (get total-earnings current-stats) earnings),
      certification-level: (get certification-level current-stats),
      insurance-coverage: (get insurance-coverage current-stats),
      member-since: (get member-since current-stats)
    })
  )
)

;; Read-Only Functions

;; Get drone details
(define-read-only (get-drone (drone-id uint))
  (map-get? drone-fleet drone-id)
)

;; Get service request details
(define-read-only (get-service-request (service-id uint))
  (map-get? service-requests service-id)
)

;; Get available drones in area
(define-read-only (get-available-drones (lat int) (lon int) (radius uint))
  ;; Simplified - would normally filter by location proximity
  (ok (var-get drone-counter))
)

;; Calculate service cost estimate
(define-read-only (calculate-service-cost (service-type (string-ascii 16)) (distance uint) (urgency uint) (weight uint))
  (ok (calculate-service-fee service-type distance urgency weight))
)

;; Get fleet operator stats
(define-read-only (get-operator-stats (operator principal))
  (map-get? fleet-operators operator)
)

;; Get safety incident details
(define-read-only (get-incident (incident-id uint))
  (map-get? safety-incidents incident-id)
)

;; Get job assignment details
(define-read-only (get-job-assignment (service-id uint) (drone-id uint))
  (map-get? job-assignments { service-id: service-id, drone-id: drone-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-drones: (var-get drone-counter),
    total-services: (var-get service-counter),
    completed-flights: (var-get total-flights-completed),
    total-distance: (var-get total-distance-flown),
    platform-revenue: (var-get platform-revenue),
    safety-incidents: (var-get incident-counter)
  })
)

;; Check flight clearance
(define-read-only (check-flight-clearance (lat int) (lon int) (altitude uint))
  (let (
    (no-fly-violation (is-in-no-fly-zone lat lon))
    (weather-clear (check-weather-clearance lat lon))
    (altitude-valid (and (>= altitude MIN_FLIGHT_ALTITUDE) (<= altitude MAX_FLIGHT_ALTITUDE)))
  )
    (ok (and (not no-fly-violation) weather-clear altitude-valid))
  )
)
