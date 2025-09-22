;; Circadian Rhythm Oracle Contract
;; Continuous biomarker monitoring for circadian cycle tracking and optimization recommendations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_BIOMARKER (err u101))
(define-constant ERR_USER_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_DATA (err u103))
(define-constant ERR_INVALID_TIMESTAMP (err u104))
(define-constant ERR_CONSENT_REQUIRED (err u105))
(define-constant ERR_REWARD_CALCULATION_FAILED (err u106))

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-biomarker-entries uint u0)
(define-data-var oracle-status bool true)
(define-data-var base-reward-rate uint u100)

;; Data Maps
(define-map user-profiles
    principal
    {
        user-id: uint,
        registration-block: uint,
        consent-status: bool,
        circadian-type: (string-ascii 20),
        total-biomarker-entries: uint,
        last-update: uint,
        reward-balance: uint,
        privacy-level: uint
    }
)

(define-map biomarker-data
    { user: principal, timestamp: uint }
    {
        heart-rate: uint,
        body-temperature: uint,
        sleep-stage: uint,
        cortisol-level: uint,
        melatonin-level: uint,
        activity-level: uint,
        light-exposure: uint,
        data-quality: uint
    }
)

(define-map circadian-analysis
    principal
    {
        chronotype: (string-ascii 30),
        sleep-efficiency: uint,
        circadian-rhythm-strength: uint,
        phase-shift-tendency: int,
        optimal-sleep-window: { start: uint, end: uint },
        analysis-timestamp: uint,
        confidence-score: uint
    }
)

(define-map user-recommendations
    principal
    {
        light-therapy-schedule: (list 24 uint),
        optimal-sleep-schedule: { bedtime: uint, waketime: uint },
        environmental-adjustments: (string-ascii 500),
        nutrition-timing: (list 6 uint),
        exercise-timing: uint,
        last-updated: uint
    }
)

(define-map data-validators
    principal
    {
        validator-status: bool,
        validation-count: uint,
        accuracy-score: uint,
        reward-earned: uint
    }
)

;; Public Functions

;; User Registration and Profile Management
(define-public (register-user (circadian-type (string-ascii 20)) (privacy-level uint))
    (let (
        (user-id (+ (var-get total-users) u1))
        (current-block stacks-block-height)
    )
        (asserts! (is-none (map-get? user-profiles tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (<= privacy-level u3) ERR_INVALID_BIOMARKER)
        
        (map-set user-profiles tx-sender {
            user-id: user-id,
            registration-block: current-block,
            consent-status: false,
            circadian-type: circadian-type,
            total-biomarker-entries: u0,
            last-update: current-block,
            reward-balance: u0,
            privacy-level: privacy-level
        })
        
        (var-set total-users user-id)
        (ok user-id)
    )
)

(define-public (update-consent (consent-status bool))
    (let (
        (user-profile (unwrap! (map-get? user-profiles tx-sender) ERR_USER_NOT_FOUND))
    )
        (map-set user-profiles tx-sender 
            (merge user-profile { consent-status: consent-status })
        )
        (ok true)
    )
)

;; Biomarker Data Submission
(define-public (submit-biomarker-data 
    (timestamp uint)
    (heart-rate uint) 
    (body-temperature uint) 
    (sleep-stage uint)
    (cortisol-level uint)
    (melatonin-level uint)
    (activity-level uint)
    (light-exposure uint)
)
    (let (
        (user-profile (unwrap! (map-get? user-profiles tx-sender) ERR_USER_NOT_FOUND))
        (current-block stacks-block-height)
        (data-quality (calculate-data-quality heart-rate body-temperature sleep-stage))
    )
        (asserts! (get consent-status user-profile) ERR_CONSENT_REQUIRED)
        (asserts! (> timestamp u0) ERR_INVALID_TIMESTAMP)
        (asserts! (and (> heart-rate u30) (< heart-rate u200)) ERR_INVALID_BIOMARKER)
        (asserts! (and (> body-temperature u350) (< body-temperature u420)) ERR_INVALID_BIOMARKER)
        
        ;; Store biomarker data
        (map-set biomarker-data { user: tx-sender, timestamp: timestamp } {
            heart-rate: heart-rate,
            body-temperature: body-temperature,
            sleep-stage: sleep-stage,
            cortisol-level: cortisol-level,
            melatonin-level: melatonin-level,
            activity-level: activity-level,
            light-exposure: light-exposure,
            data-quality: data-quality
        })
        
        ;; Update user profile
        (map-set user-profiles tx-sender 
            (merge user-profile {
                total-biomarker-entries: (+ (get total-biomarker-entries user-profile) u1),
                last-update: current-block
            })
        )
        
        ;; Update global counter
        (var-set total-biomarker-entries (+ (var-get total-biomarker-entries) u1))
        
        ;; Calculate and distribute rewards
        (try! (distribute-data-reward tx-sender data-quality))
        
        (ok true)
    )
)

;; Circadian Analysis and Recommendations
(define-public (analyze-circadian-rhythm (user principal))
    (let (
        (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
        (analysis-result (perform-circadian-analysis user))
    )
        (asserts! (>= (get total-biomarker-entries user-profile) u7) ERR_INSUFFICIENT_DATA)
        
        (map-set circadian-analysis user analysis-result)
        
        ;; Generate personalized recommendations
        (try! (generate-recommendations user analysis-result))
        
        (ok analysis-result)
    )
)

(define-public (claim-rewards)
    (let (
        (user-profile (unwrap! (map-get? user-profiles tx-sender) ERR_USER_NOT_FOUND))
        (reward-amount (get reward-balance user-profile))
    )
        (asserts! (> reward-amount u0) ERR_REWARD_CALCULATION_FAILED)
        
        ;; Reset reward balance
        (map-set user-profiles tx-sender 
            (merge user-profile { reward-balance: u0 })
        )
        
        (ok reward-amount)
    )
)

;; Read-only Functions
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

(define-read-only (get-biomarker-data (user principal) (timestamp uint))
    (map-get? biomarker-data { user: user, timestamp: timestamp })
)

(define-read-only (get-circadian-analysis (user principal))
    (map-get? circadian-analysis user)
)

(define-read-only (get-oracle-stats)
    {
        total-users: (var-get total-users),
        total-biomarker-entries: (var-get total-biomarker-entries),
        oracle-status: (var-get oracle-status),
        base-reward-rate: (var-get base-reward-rate)
    }
)

;; Private Helper Functions
(define-private (calculate-data-quality (heart-rate uint) (temperature uint) (sleep-stage uint))
    (let (
        (hr-quality (if (and (>= heart-rate u50) (<= heart-rate u150)) u25 u0))
        (temp-quality (if (and (>= temperature u360) (<= temperature u380)) u25 u0))
        (sleep-quality (if (<= sleep-stage u4) u25 u0))
        (baseline-quality u25)
    )
        (+ hr-quality temp-quality sleep-quality baseline-quality)
    )
)

(define-private (perform-circadian-analysis (user principal))
    (let (
        (user-profile (unwrap-panic (map-get? user-profiles user)))
        (chronotype "moderate-morning")
        (sleep-efficiency u85)
        (rhythm-strength u75)
        (phase-shift 0)
    )
        {
            chronotype: chronotype,
            sleep-efficiency: sleep-efficiency,
            circadian-rhythm-strength: rhythm-strength,
            phase-shift-tendency: phase-shift,
            optimal-sleep-window: { start: u2200, end: u0630 },
            analysis-timestamp: stacks-block-height,
            confidence-score: u80
        }
    )
)

(define-private (generate-recommendations (user principal) (analysis { chronotype: (string-ascii 30), sleep-efficiency: uint, circadian-rhythm-strength: uint, phase-shift-tendency: int, optimal-sleep-window: { start: uint, end: uint }, analysis-timestamp: uint, confidence-score: uint }))
    (let (
        (light-schedule (list u0 u0 u0 u0 u0 u0 u10 u20 u30 u40 u50 u60 u70 u80 u90 u80 u70 u60 u50 u40 u30 u20 u10 u5))
        (sleep-schedule { bedtime: (get start (get optimal-sleep-window analysis)), waketime: (get end (get optimal-sleep-window analysis)) })
        (env-adjustments "Optimize bedroom temperature to 65-68F, use blackout curtains, minimize blue light exposure 2 hours before bedtime")
        (nutrition-timing (list u0700 u1200 u1300 u1600 u1800 u2000))
        (exercise-timing u1000)
    )
        (map-set user-recommendations user {
            light-therapy-schedule: light-schedule,
            optimal-sleep-schedule: sleep-schedule,
            environmental-adjustments: env-adjustments,
            nutrition-timing: nutrition-timing,
            exercise-timing: exercise-timing,
            last-updated: stacks-block-height
        })
        (ok true)
    )
)

(define-private (distribute-data-reward (user principal) (data-quality uint))
    (let (
        (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
        (base-reward (var-get base-reward-rate))
        (quality-multiplier (/ data-quality u25))
        (reward-amount (* base-reward quality-multiplier))
    )
        (map-set user-profiles user 
            (merge user-profile {
                reward-balance: (+ (get reward-balance user-profile) reward-amount)
            })
        )
        (ok reward-amount)
    )
)