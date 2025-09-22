;; Therapy Optimization Automation Contract
;; Automated light therapy scheduling and sleep environment adjustments based on individual biorhythm patterns

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_THERAPY_SESSION (err u201))
(define-constant ERR_USER_NOT_ENROLLED (err u202))
(define-constant ERR_DEVICE_NOT_REGISTERED (err u203))
(define-constant ERR_INVALID_SCHEDULE (err u204))
(define-constant ERR_SESSION_CONFLICT (err u205))
(define-constant ERR_THERAPY_NOT_ACTIVE (err u206))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u207))

;; Data Variables
(define-data-var total-enrolled-users uint u0)
(define-data-var total-therapy-sessions uint u0)
(define-data-var system-status bool true)
(define-data-var default-session-duration uint u30)
(define-data-var max-daily-sessions uint u4)

;; Data Maps
(define-map user-enrollment
    principal
    {
        enrollment-id: uint,
        enrollment-date: uint,
        therapy-plan: (string-ascii 50),
        active-status: bool,
        total-sessions-completed: uint,
        last-session: uint,
        preferences: { auto-adjust: bool, notification-enabled: bool, max-intensity: uint },
        effectiveness-score: uint
    }
)

(define-map registered-devices
    { user: principal, device-id: (string-ascii 50) }
    {
        device-type: (string-ascii 30),
        device-status: bool,
        last-communication: uint,
        capabilities: { light-therapy: bool, temperature-control: bool, sound-therapy: bool },
        current-settings: { intensity: uint, color-temperature: uint, duration: uint },
        calibration-data: { baseline-lux: uint, color-accuracy: uint }
    }
)

(define-map therapy-schedules
    principal
    {
        morning-session: { start-time: uint, duration: uint, intensity: uint, color-temp: uint },
        afternoon-session: { start-time: uint, duration: uint, intensity: uint, color-temp: uint },
        evening-session: { start-time: uint, duration: uint, intensity: uint, color-temp: uint },
        night-session: { start-time: uint, duration: uint, intensity: uint, color-temp: uint },
        schedule-version: uint,
        last-updated: uint,
        auto-adjustment-enabled: bool
    }
)

(define-map therapy-sessions
    { user: principal, session-id: uint }
    {
        session-type: (string-ascii 20),
        start-time: uint,
        end-time: uint,
        planned-duration: uint,
        actual-duration: uint,
        light-intensity: uint,
        color-temperature: uint,
        environmental-adjustments: (string-ascii 200),
        user-feedback: uint,
        effectiveness-rating: uint,
        device-used: (string-ascii 50),
        completion-status: bool
    }
)

(define-map environmental-controls
    principal
    {
        temperature-schedule: (list 24 uint),
        lighting-schedule: (list 24 uint),
        humidity-schedule: (list 24 uint),
        sound-schedule: (list 24 (string-ascii 30)),
        blackout-schedule: (list 24 bool),
        air-quality-controls: { filtration: bool, circulation: uint },
        smart-wake-enabled: bool,
        bedtime-routine: (string-ascii 300)
    }
)

(define-map therapy-effectiveness
    principal
    {
        sleep-quality-improvement: uint,
        energy-level-improvement: uint,
        mood-stability: uint,
        circadian-alignment: uint,
        overall-satisfaction: uint,
        adherence-rate: uint,
        last-assessment: uint,
        improvement-trend: int
    }
)

;; Public Functions

;; User Enrollment and Management
(define-public (enroll-in-therapy (therapy-plan (string-ascii 50)))
    (let (
        (enrollment-id (+ (var-get total-enrolled-users) u1))
        (current-block stacks-block-height)
    )
        (asserts! (is-none (map-get? user-enrollment tx-sender)) ERR_UNAUTHORIZED)
        
        (map-set user-enrollment tx-sender {
            enrollment-id: enrollment-id,
            enrollment-date: current-block,
            therapy-plan: therapy-plan,
            active-status: true,
            total-sessions-completed: u0,
            last-session: u0,
            preferences: { auto-adjust: true, notification-enabled: true, max-intensity: u80 },
            effectiveness-score: u0
        })
        
        (var-set total-enrolled-users enrollment-id)
        (ok enrollment-id)
    )
)

(define-public (update-therapy-preferences 
    (auto-adjust bool) 
    (notifications bool) 
    (max-intensity uint)
)
    (let (
        (enrollment (unwrap! (map-get? user-enrollment tx-sender) ERR_USER_NOT_ENROLLED))
    )
        (asserts! (and (>= max-intensity u10) (<= max-intensity u100)) ERR_INVALID_THERAPY_SESSION)
        
        (map-set user-enrollment tx-sender 
            (merge enrollment {
                preferences: { auto-adjust: auto-adjust, notification-enabled: notifications, max-intensity: max-intensity }
            })
        )
        
        (ok true)
    )
)

;; Device Registration and Management
(define-public (register-therapy-device 
    (device-id (string-ascii 50))
    (device-type (string-ascii 30))
    (light-therapy bool)
    (temperature-control bool)
    (sound-therapy bool)
)
    (let (
        (enrollment (unwrap! (map-get? user-enrollment tx-sender) ERR_USER_NOT_ENROLLED))
    )
        (map-set registered-devices { user: tx-sender, device-id: device-id } {
            device-type: device-type,
            device-status: true,
            last-communication: stacks-block-height,
            capabilities: { light-therapy: light-therapy, temperature-control: temperature-control, sound-therapy: sound-therapy },
            current-settings: { intensity: u50, color-temperature: u5000, duration: (var-get default-session-duration) },
            calibration-data: { baseline-lux: u1000, color-accuracy: u95 }
        })
        
        (ok true)
    )
)

;; Therapy Schedule Management
(define-public (create-therapy-schedule 
    (morning-start uint) (morning-duration uint) (morning-intensity uint) (morning-color uint)
    (afternoon-start uint) (afternoon-duration uint) (afternoon-intensity uint) (afternoon-color uint)
    (evening-start uint) (evening-duration uint) (evening-intensity uint) (evening-color uint)
    (night-start uint) (night-duration uint) (night-intensity uint) (night-color uint)
)
    (let (
        (enrollment (unwrap! (map-get? user-enrollment tx-sender) ERR_USER_NOT_ENROLLED))
        (max-intensity (get max-intensity (get preferences enrollment)))
    )
        (asserts! (and (<= morning-intensity max-intensity) (<= afternoon-intensity max-intensity) 
                      (<= evening-intensity max-intensity) (<= night-intensity max-intensity)) ERR_INVALID_THERAPY_SESSION)
        
        (map-set therapy-schedules tx-sender {
            morning-session: { start-time: morning-start, duration: morning-duration, intensity: morning-intensity, color-temp: morning-color },
            afternoon-session: { start-time: afternoon-start, duration: afternoon-duration, intensity: afternoon-intensity, color-temp: afternoon-color },
            evening-session: { start-time: evening-start, duration: evening-duration, intensity: evening-intensity, color-temp: evening-color },
            night-session: { start-time: night-start, duration: night-duration, intensity: night-intensity, color-temp: night-color },
            schedule-version: u1,
            last-updated: stacks-block-height,
            auto-adjustment-enabled: (get auto-adjust (get preferences enrollment))
        })
        
        (ok true)
    )
)

;; Therapy Session Execution
(define-public (start-therapy-session 
    (session-type (string-ascii 20))
    (device-id (string-ascii 50))
    (planned-duration uint)
    (light-intensity uint)
    (color-temperature uint)
)
    (let (
        (enrollment (unwrap! (map-get? user-enrollment tx-sender) ERR_USER_NOT_ENROLLED))
        (device (unwrap! (map-get? registered-devices { user: tx-sender, device-id: device-id }) ERR_DEVICE_NOT_REGISTERED))
        (session-id (+ (get total-sessions-completed enrollment) u1))
    )
        (asserts! (get active-status enrollment) ERR_THERAPY_NOT_ACTIVE)
        (asserts! (get device-status device) ERR_DEVICE_NOT_REGISTERED)
        
        ;; Record therapy session
        (map-set therapy-sessions { user: tx-sender, session-id: session-id } {
            session-type: session-type,
            start-time: stacks-block-height,
            end-time: u0,
            planned-duration: planned-duration,
            actual-duration: u0,
            light-intensity: light-intensity,
            color-temperature: color-temperature,
            environmental-adjustments: "Temperature adjusted to optimal range, ambient lighting dimmed",
            user-feedback: u0,
            effectiveness-rating: u0,
            device-used: device-id,
            completion-status: false
        })
        
        ;; Update enrollment stats
        (map-set user-enrollment tx-sender 
            (merge enrollment {
                total-sessions-completed: session-id,
                last-session: stacks-block-height
            })
        )
        
        (var-set total-therapy-sessions (+ (var-get total-therapy-sessions) u1))
        (ok session-id)
    )
)

(define-public (complete-therapy-session 
    (session-id uint)
    (user-feedback uint)
    (effectiveness-rating uint)
)
    (let (
        (session (unwrap! (map-get? therapy-sessions { user: tx-sender, session-id: session-id }) ERR_INVALID_THERAPY_SESSION))
        (start-time (get start-time session))
        (actual-duration (- stacks-block-height start-time))
    )
        (asserts! (not (get completion-status session)) ERR_SESSION_CONFLICT)
        (asserts! (and (<= user-feedback u10) (<= effectiveness-rating u10)) ERR_INVALID_THERAPY_SESSION)
        
        ;; Update session completion
        (map-set therapy-sessions { user: tx-sender, session-id: session-id }
            (merge session {
                end-time: stacks-block-height,
                actual-duration: actual-duration,
                user-feedback: user-feedback,
                effectiveness-rating: effectiveness-rating,
                completion-status: true
            })
        )
        
        ;; Update effectiveness tracking
        (try! (update-effectiveness-metrics tx-sender effectiveness-rating))
        
        (ok true)
    )
)

;; Environmental Control Management
(define-public (configure-environmental-controls 
    (temperature-schedule (list 24 uint))
    (lighting-schedule (list 24 uint))
    (humidity-schedule (list 24 uint))
    (sound-schedule (list 24 (string-ascii 30)))
    (smart-wake-enabled bool)
)
    (let (
        (enrollment (unwrap! (map-get? user-enrollment tx-sender) ERR_USER_NOT_ENROLLED))
        (blackout-schedule (list true true true true true true false false false false false false false false false false false false false true true true true true))
    )
        (map-set environmental-controls tx-sender {
            temperature-schedule: temperature-schedule,
            lighting-schedule: lighting-schedule,
            humidity-schedule: humidity-schedule,
            sound-schedule: sound-schedule,
            blackout-schedule: blackout-schedule,
            air-quality-controls: { filtration: true, circulation: u3 },
            smart-wake-enabled: smart-wake-enabled,
            bedtime-routine: "Gradual temperature reduction, dim lighting transition, white noise activation, air purifier on"
        })
        
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-user-enrollment (user principal))
    (map-get? user-enrollment user)
)

(define-read-only (get-device-info (user principal) (device-id (string-ascii 50)))
    (map-get? registered-devices { user: user, device-id: device-id })
)

(define-read-only (get-therapy-schedule (user principal))
    (map-get? therapy-schedules user)
)

(define-read-only (get-therapy-session (user principal) (session-id uint))
    (map-get? therapy-sessions { user: user, session-id: session-id })
)

(define-read-only (get-environmental-controls (user principal))
    (map-get? environmental-controls user)
)

(define-read-only (get-effectiveness-data (user principal))
    (map-get? therapy-effectiveness user)
)

(define-read-only (get-system-stats)
    {
        total-enrolled-users: (var-get total-enrolled-users),
        total-therapy-sessions: (var-get total-therapy-sessions),
        system-status: (var-get system-status),
        default-session-duration: (var-get default-session-duration),
        max-daily-sessions: (var-get max-daily-sessions)
    }
)

;; Private Helper Functions
(define-private (update-effectiveness-metrics (user principal) (session-rating uint))
    (let (
        (current-effectiveness (default-to 
            { sleep-quality-improvement: u50, energy-level-improvement: u50, mood-stability: u50, 
              circadian-alignment: u50, overall-satisfaction: u50, adherence-rate: u100, 
              last-assessment: stacks-block-height, improvement-trend: 0 }
            (map-get? therapy-effectiveness user)
        ))
        (new-satisfaction (/ (+ (get overall-satisfaction current-effectiveness) session-rating) u2))
    )
        (map-set therapy-effectiveness user 
            (merge current-effectiveness {
                overall-satisfaction: new-satisfaction,
                last-assessment: stacks-block-height
            })
        )
        (ok true)
    )
)