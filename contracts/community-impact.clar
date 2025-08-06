;; Mining Community Impact Assessment Contract
;; Monitors effects of mining operations on local communities

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-CONSULTATION-NOT-FOUND (err u202))
(define-constant ERR-MITIGATION-NOT-FOUND (err u203))
(define-constant ERR-COMPENSATION-NOT-FOUND (err u204))

;; Data Variables
(define-data-var assessment-counter uint u0)
(define-data-var consultation-counter uint u0)
(define-data-var mitigation-counter uint u0)
(define-data-var compensation-counter uint u0)

;; Data Maps
(define-map impact-assessments uint {
  permit-id: uint,
  affected-communities: (list 10 (string-ascii 100)),
  assessment-date: uint,
  assessor: principal,
  environmental-impact: uint,
  social-impact: uint,
  economic-impact: uint,
  health-impact: uint,
  cultural-impact: uint,
  overall-score: uint,
  status: (string-ascii 20),
  community-consent: bool
})

(define-map community-consultations uint {
  assessment-id: uint,
  community-name: (string-ascii 100),
  consultation-date: uint,
  attendees: uint,
  concerns-raised: (list 10 (string-ascii 200)),
  agreements-reached: (list 10 (string-ascii 200)),
  follow-up-required: bool,
  satisfaction-score: uint
})

(define-map mitigation-measures uint {
  assessment-id: uint,
  measure-type: (string-ascii 100),
  description: (string-ascii 500),
  implementation-date: uint,
  completion-target: uint,
  responsible-party: principal,
  budget-allocated: uint,
  status: (string-ascii 20),
  effectiveness-score: uint
})

(define-map compensation-payments uint {
  assessment-id: uint,
  community-name: (string-ascii 100),
  compensation-type: (string-ascii 100),
  amount: uint,
  payment-date: uint,
  recipient: principal,
  purpose: (string-ascii 200),
  verified: bool
})

(define-map assessment-consultations uint (list 20 uint))
(define-map assessment-mitigations uint (list 30 uint))
(define-map assessment-compensations uint (list 50 uint))
(define-map authorized-assessors principal bool)
(define-map community-representatives (string-ascii 100) principal)

;; Public Functions

;; Conduct impact assessment
(define-public (conduct-assessment (permit-id uint) (affected-communities (list 10 (string-ascii 100))) (environmental-impact uint) (social-impact uint) (economic-impact uint) (health-impact uint) (cultural-impact uint))
  (let ((assessment-id (+ (var-get assessment-counter) u1))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (overall-score (/ (+ environmental-impact social-impact economic-impact health-impact cultural-impact) u5)))

    (asserts! (default-to false (map-get? authorized-assessors tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (<= environmental-impact u100) ERR-INVALID-INPUT)
    (asserts! (<= social-impact u100) ERR-INVALID-INPUT)
    (asserts! (<= economic-impact u100) ERR-INVALID-INPUT)
    (asserts! (<= health-impact u100) ERR-INVALID-INPUT)
    (asserts! (<= cultural-impact u100) ERR-INVALID-INPUT)
    (asserts! (> (len affected-communities) u0) ERR-INVALID-INPUT)

    ;; Record the assessment
    (map-set impact-assessments assessment-id {
      permit-id: permit-id,
      affected-communities: affected-communities,
      assessment-date: current-time,
      assessor: tx-sender,
      environmental-impact: environmental-impact,
      social-impact: social-impact,
      economic-impact: economic-impact,
      health-impact: health-impact,
      cultural-impact: cultural-impact,
      overall-score: overall-score,
      status: "pending",
      community-consent: false
    })

    (var-set assessment-counter assessment-id)
    (ok assessment-id)))

;; Record community consultation
(define-public (record-consultation (assessment-id uint) (community-name (string-ascii 100)) (attendees uint) (concerns-raised (list 10 (string-ascii 200))) (agreements-reached (list 10 (string-ascii 200))) (satisfaction-score uint))
  (let ((consultation-id (+ (var-get consultation-counter) u1))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (assessment (unwrap! (map-get? impact-assessments assessment-id) ERR-ASSESSMENT-NOT-FOUND))
        (existing-consultations (default-to (list) (map-get? assessment-consultations assessment-id))))

    (asserts! (default-to false (map-get? authorized-assessors tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> attendees u0) ERR-INVALID-INPUT)
    (asserts! (<= satisfaction-score u100) ERR-INVALID-INPUT)
    (asserts! (< (len community-name) u101) ERR-INVALID-INPUT)

    ;; Record the consultation
    (map-set community-consultations consultation-id {
      assessment-id: assessment-id,
      community-name: community-name,
      consultation-date: current-time,
      attendees: attendees,
      concerns-raised: concerns-raised,
      agreements-reached: agreements-reached,
      follow-up-required: (< satisfaction-score u70),
      satisfaction-score: satisfaction-score
    })

    ;; Add consultation to assessment's consultation list
    (map-set assessment-consultations assessment-id (unwrap-panic (as-max-len? (append existing-consultations consultation-id) u20)))

    (var-set consultation-counter consultation-id)
    (ok consultation-id)))

;; Add mitigation measure
(define-public (add-mitigation (assessment-id uint) (measure-type (string-ascii 100)) (description (string-ascii 500)) (completion-target-days uint) (responsible-party principal) (budget-allocated uint))
  (let ((mitigation-id (+ (var-get mitigation-counter) u1))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (completion-target (+ current-time (* completion-target-days u86400)))
        (assessment (unwrap! (map-get? impact-assessments assessment-id) ERR-ASSESSMENT-NOT-FOUND))
        (existing-mitigations (default-to (list) (map-get? assessment-mitigations assessment-id))))

    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (< (len measure-type) u101) ERR-INVALID-INPUT)
    (asserts! (< (len description) u501) ERR-INVALID-INPUT)
    (asserts! (> completion-target-days u0) ERR-INVALID-INPUT)
    (asserts! (> budget-allocated u0) ERR-INVALID-INPUT)

    ;; Record the mitigation measure
    (map-set mitigation-measures mitigation-id {
      assessment-id: assessment-id,
      measure-type: measure-type,
      description: description,
      implementation-date: current-time,
      completion-target: completion-target,
      responsible-party: responsible-party,
      budget-allocated: budget-allocated,
      status: "planned",
      effectiveness-score: u0
    })

    ;; Add mitigation to assessment's mitigation list
    (map-set assessment-mitigations assessment-id (unwrap-panic (as-max-len? (append existing-mitigations mitigation-id) u30)))

    (var-set mitigation-counter mitigation-id)
    (ok mitigation-id)))

;; Record compensation payment
(define-public (record-compensation (assessment-id uint) (community-name (string-ascii 100)) (compensation-type (string-ascii 100)) (amount uint) (recipient principal) (purpose (string-ascii 200)))
  (let ((compensation-id (+ (var-get compensation-counter) u1))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (assessment (unwrap! (map-get? impact-assessments assessment-id) ERR-ASSESSMENT-NOT-FOUND))
        (existing-compensations (default-to (list) (map-get? assessment-compensations assessment-id))))

    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (asserts! (< (len community-name) u101) ERR-INVALID-INPUT)
    (asserts! (< (len compensation-type) u101) ERR-INVALID-INPUT)
    (asserts! (< (len purpose) u201) ERR-INVALID-INPUT)

    ;; Record the compensation
    (map-set compensation-payments compensation-id {
      assessment-id: assessment-id,
      community-name: community-name,
      compensation-type: compensation-type,
      amount: amount,
      payment-date: current-time,
      recipient: recipient,
      purpose: purpose,
      verified: false
    })

    ;; Add compensation to assessment's compensation list
    (map-set assessment-compensations assessment-id (unwrap-panic (as-max-len? (append existing-compensations compensation-id) u50)))

    (var-set compensation-counter compensation-id)
    (ok compensation-id)))

;; Update mitigation status
(define-public (update-mitigation-status (mitigation-id uint) (status (string-ascii 20)) (effectiveness-score uint))
  (let ((mitigation (unwrap! (map-get? mitigation-measures mitigation-id) ERR-MITIGATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get responsible-party mitigation)) ERR-NOT-AUTHORIZED)
    (asserts! (<= effectiveness-score u100) ERR-INVALID-INPUT)
    (asserts! (< (len status) u21) ERR-INVALID-INPUT)

    (map-set mitigation-measures mitigation-id (merge mitigation {
      status: status,
      effectiveness-score: effectiveness-score
    }))
    (ok true)))

;; Set community consent
(define-public (set-community-consent (assessment-id uint) (consent bool))
  (let ((assessment (unwrap! (map-get? impact-assessments assessment-id) ERR-ASSESSMENT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set impact-assessments assessment-id (merge assessment {
      community-consent: consent,
      status: (if consent "approved" "rejected")
    }))
    (ok true)))

;; Verify compensation payment
(define-public (verify-compensation (compensation-id uint))
  (let ((compensation (unwrap! (map-get? compensation-payments compensation-id) ERR-COMPENSATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set compensation-payments compensation-id (merge compensation {verified: true}))
    (ok true)))

;; Authorize assessor
(define-public (authorize-assessor (assessor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-assessors assessor true)
    (ok true)))

;; Set community representative
(define-public (set-community-representative (community-name (string-ascii 100)) (representative principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set community-representatives community-name representative)
    (ok true)))

;; Read-only Functions

;; Get impact assessment
(define-read-only (get-assessment (assessment-id uint))
  (map-get? impact-assessments assessment-id))

;; Get consultation details
(define-read-only (get-consultation (consultation-id uint))
  (map-get? community-consultations consultation-id))

;; Get mitigation measure
(define-read-only (get-mitigation (mitigation-id uint))
  (map-get? mitigation-measures mitigation-id))

;; Get compensation payment
(define-read-only (get-compensation (compensation-id uint))
  (map-get? compensation-payments compensation-id))

;; Get assessment consultations
(define-read-only (get-assessment-consultations (assessment-id uint))
  (map-get? assessment-consultations assessment-id))

;; Get assessment mitigations
(define-read-only (get-assessment-mitigations (assessment-id uint))
  (map-get? assessment-mitigations assessment-id))

;; Get assessment compensations
(define-read-only (get-assessment-compensations (assessment-id uint))
  (map-get? assessment-compensations assessment-id))

;; Check if assessor is authorized
(define-read-only (is-authorized-assessor (assessor principal))
  (default-to false (map-get? authorized-assessors assessor)))

;; Get community representative
(define-read-only (get-community-representative (community-name (string-ascii 100)))
  (map-get? community-representatives community-name))

;; Get assessment counter
(define-read-only (get-assessment-counter)
  (var-get assessment-counter))

;; Calculate average satisfaction score
(define-read-only (calculate-average-satisfaction (assessment-id uint))
  (match (map-get? assessment-consultations assessment-id)
    consultations (let ((total-score (fold sum-satisfaction-scores consultations u0))
                        (total-consultations (len consultations)))
                    (if (> total-consultations u0)
                      (/ total-score total-consultations)
                      u0))
    u0))

;; Helper function to sum satisfaction scores
(define-private (sum-satisfaction-scores (consultation-id uint) (total uint))
  (match (map-get? community-consultations consultation-id)
    consultation (+ total (get satisfaction-score consultation))
    total))
