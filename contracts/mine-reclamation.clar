;; Mine Reclamation and Restoration Contract
;; Manages rehabilitation of abandoned mining sites and environmental cleanup

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-INSUFFICIENT-BOND (err u400))
(define-constant ERR-PROJECT-COMPLETED (err u401))
(define-constant ERR-MILESTONE-NOT-FOUND (err u402))
(define-constant ERR-INVALID-STATUS (err u403))

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps
(define-map reclamation-projects uint {
  site-location: {x: uint, y: uint},
  responsible-party: principal,
  restoration-type: (string-ascii 100),
  bond-amount: uint,
  bond-paid: uint,
  start-date: uint,
  target-completion: uint,
  actual-completion: (optional uint),
  status: (string-ascii 20),
  environmental-score: uint,
  community-approval: bool
})

(define-map project-milestones uint {
  project-id: uint,
  milestone-name: (string-ascii 100),
  target-date: uint,
  completion-date: (optional uint),
  verification-required: bool,
  verified: bool,
  payment-amount: uint,
  payment-released: bool
})

(define-map project-milestone-list uint (list 20 uint))
(define-map site-bonds {x: uint, y: uint} uint)
(define-map authorized-verifiers principal bool)

;; Public Functions

;; Start reclamation project
(define-public (start-reclamation (site-location {x: uint, y: uint}) (restoration-type (string-ascii 100)) (bond-amount uint) (target-completion-days uint))
  (let ((project-id (+ (var-get project-counter) u1))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (target-completion (+ current-time (* target-completion-days u86400))))

    (asserts! (> bond-amount u0) ERR-INVALID-INPUT)
    (asserts! (> target-completion-days u0) ERR-INVALID-INPUT)
    (asserts! (< (len restoration-type) u101) ERR-INVALID-INPUT)

    ;; Record the project
    (map-set reclamation-projects project-id {
      site-location: site-location,
      responsible-party: tx-sender,
      restoration-type: restoration-type,
      bond-amount: bond-amount,
      bond-paid: u0,
      start-date: current-time,
      target-completion: target-completion,
      actual-completion: none,
      status: "planning",
      environmental-score: u0,
      community-approval: false
    })

    ;; Track site bond requirement
    (map-set site-bonds site-location bond-amount)

    (var-set project-counter project-id)
    (ok project-id)))

;; Pay reclamation bond
(define-public (pay-bond (project-id uint) (amount uint))
  (let ((project (unwrap! (map-get? reclamation-projects project-id) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get responsible-party project)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (asserts! (<= (+ (get bond-paid project) amount) (get bond-amount project)) ERR-INVALID-INPUT)

    (let ((new-bond-paid (+ (get bond-paid project) amount)))
      (map-set reclamation-projects project-id (merge project {
        bond-paid: new-bond-paid,
        status: (if (>= new-bond-paid (get bond-amount project)) "active" (get status project))
      }))
      (ok true))))

;; Add project milestone
(define-public (add-milestone (project-id uint) (milestone-name (string-ascii 100)) (target-days uint) (verification-required bool) (payment-amount uint))
  (let ((milestone-id (+ (var-get milestone-counter) u1))
        (project (unwrap! (map-get? reclamation-projects project-id) ERR-PROJECT-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (target-date (+ current-time (* target-days u86400)))
        (existing-milestones (default-to (list) (map-get? project-milestone-list project-id))))

    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (< (len milestone-name) u101) ERR-INVALID-INPUT)
    (asserts! (> target-days u0) ERR-INVALID-INPUT)

    ;; Record the milestone
    (map-set project-milestones milestone-id {
      project-id: project-id,
      milestone-name: milestone-name,
      target-date: target-date,
      completion-date: none,
      verification-required: verification-required,
      verified: false,
      payment-amount: payment-amount,
      payment-released: false
    })

    ;; Add milestone to project's milestone list
    (map-set project-milestone-list project-id (unwrap-panic (as-max-len? (append existing-milestones milestone-id) u20)))

    (var-set milestone-counter milestone-id)
    (ok milestone-id)))

;; Complete milestone
(define-public (complete-milestone (milestone-id uint))
  (let ((milestone (unwrap! (map-get? project-milestones milestone-id) ERR-MILESTONE-NOT-FOUND))
        (project (unwrap! (map-get? reclamation-projects (get project-id milestone)) ERR-PROJECT-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-eq tx-sender (get responsible-party project)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (get completion-date milestone)) ERR-INVALID-STATUS)

    (map-set project-milestones milestone-id (merge milestone {
      completion-date: (some current-time),
      verified: (not (get verification-required milestone))
    }))
    (ok true)))

;; Verify milestone
(define-public (verify-milestone (milestone-id uint) (approved bool))
  (let ((milestone (unwrap! (map-get? project-milestones milestone-id) ERR-MILESTONE-NOT-FOUND)))
    (asserts! (default-to false (map-get? authorized-verifiers tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (get verification-required milestone) ERR-INVALID-INPUT)
    (asserts! (is-some (get completion-date milestone)) ERR-INVALID-STATUS)

    (map-set project-milestones milestone-id (merge milestone {verified: approved}))
    (ok true)))

;; Release milestone payment
(define-public (release-payment (milestone-id uint))
  (let ((milestone (unwrap! (map-get? project-milestones milestone-id) ERR-MILESTONE-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (get verified milestone) ERR-INVALID-STATUS)
    (asserts! (not (get payment-released milestone)) ERR-INVALID-STATUS)

    (map-set project-milestones milestone-id (merge milestone {payment-released: true}))
    (ok (get payment-amount milestone))))

;; Complete project
(define-public (complete-project (project-id uint) (environmental-score uint))
  (let ((project (unwrap! (map-get? reclamation-projects project-id) ERR-PROJECT-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= environmental-score u100) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status project) "active") ERR-INVALID-STATUS)

    (map-set reclamation-projects project-id (merge project {
      actual-completion: (some current-time),
      status: "completed",
      environmental-score: environmental-score
    }))
    (ok true)))

;; Set community approval
(define-public (set-community-approval (project-id uint) (approved bool))
  (let ((project (unwrap! (map-get? reclamation-projects project-id) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set reclamation-projects project-id (merge project {community-approval: approved}))
    (ok true)))

;; Authorize verifier
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers verifier true)
    (ok true)))

;; Revoke verifier authorization
(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete authorized-verifiers verifier)
    (ok true)))

;; Read-only Functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? reclamation-projects project-id))

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
  (map-get? project-milestones milestone-id))

;; Get project milestones
(define-read-only (get-project-milestones (project-id uint))
  (map-get? project-milestone-list project-id))

;; Get site bond requirement
(define-read-only (get-site-bond (location {x: uint, y: uint}))
  (map-get? site-bonds location))

;; Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
  (default-to false (map-get? authorized-verifiers verifier)))

;; Get project counter
(define-read-only (get-project-counter)
  (var-get project-counter))

;; Get milestone counter
(define-read-only (get-milestone-counter)
  (var-get milestone-counter))

;; Check project completion status
(define-read-only (is-project-completed (project-id uint))
  (match (map-get? reclamation-projects project-id)
    project (is-eq (get status project) "completed")
    false))

;; Calculate project progress
(define-read-only (calculate-progress (project-id uint))
  (match (map-get? project-milestone-list project-id)
    milestones (let ((total-milestones (len milestones))
                     (completed-milestones (fold count-completed-milestones milestones u0)))
                 (if (> total-milestones u0)
                   (/ (* completed-milestones u100) total-milestones)
                   u0))
    u0))

;; Helper function to count completed milestones
(define-private (count-completed-milestones (milestone-id uint) (count uint))
  (match (map-get? project-milestones milestone-id)
    milestone (if (get verified milestone) (+ count u1) count)
    count))
