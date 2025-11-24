;; Helper function for default values
(define-private (default-of (value (optional { amount: uint, backed-block: uint })))
  (default-to { amount: u0, backed-block: u0 } value)
);; Solar Collective - Community-Funded Renewable Energy Platform
;; Built on Stacks Blockchain using Clarity

;; Contract Owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u1))
(define-constant ERR-INVALID-AMOUNT (err u2))
(define-constant ERR-PROJECT-NOT-FOUND (err u3))
(define-constant ERR-PROJECT-CLOSED (err u4))
(define-constant ERR-INSUFFICIENT-FUNDS (err u5))
(define-constant ERR-ALREADY-BACKED (err u6))
(define-constant ERR-INVALID-STATUS (err u7))

;; Data structures
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    location: (string-utf8 256),
    target-amount: uint,
    raised-amount: uint,
    status: (string-ascii 20),
    created-block: uint,
    completion-target: uint,
    energy-output: uint
  }
)

(define-map project-backers
  { project-id: uint, backer: principal }
  { amount: uint, backed-block: uint }
)

(define-map project-rewards
  { project-id: uint }
  { tokens-per-unit: uint, distribution-started: bool }
)

(define-data-var project-counter uint u0)
(define-data-var total-funded uint u0)

;; Create a new solar energy project
(define-public (create-project
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (location (string-utf8 256))
  (target-amount uint)
  (completion-target uint)
)
  (let ((project-id (+ (var-get project-counter) u1)))
    (asserts! (> target-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> completion-target burn-block-height) ERR-INVALID-STATUS)
    
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        location: location,
        target-amount: target-amount,
        raised-amount: u0,
        status: "active",
        created-block: burn-block-height,
        completion-target: completion-target,
        energy-output: u0
      }
    )
    
    (map-set project-rewards
      { project-id: project-id }
      { tokens-per-unit: u100, distribution-started: false }
    )
    
    (var-set project-counter project-id)
    (ok project-id)
  )
)

;; Back a project with STX
(define-public (back-project (project-id uint) (amount uint))
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (current-backing (default-to { amount: u0, backed-block: u0 } (map-get? project-backers { project-id: project-id, backer: tx-sender })))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-eq (get status project) "active") ERR-PROJECT-CLOSED)
    (asserts! (< (get raised-amount project) (get target-amount project)) ERR-PROJECT-CLOSED)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (let ((new-raised (+ (get raised-amount project) amount)))
      (map-set projects
        { project-id: project-id }
        (merge project { raised-amount: new-raised })
      )
    )
    
    (map-set project-backers
      { project-id: project-id, backer: tx-sender }
      {
        amount: (+ (get amount current-backing) amount),
        backed-block: burn-block-height
      }
    )
    
    (var-set total-funded (+ (var-get total-funded) amount))
    (ok true)
  )
)

;; Complete a project and mark it as operational
(define-public (complete-project (project-id uint) (energy-output uint))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner project)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status project) "active") ERR-INVALID-STATUS)
    (asserts! (>= (get raised-amount project) (get target-amount project)) ERR-INSUFFICIENT-FUNDS)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: "operational", energy-output: energy-output })
    )
    (ok true)
  )
)

;; Distribute rewards to backers (called by project owner)
(define-public (distribute-rewards (project-id uint))
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (rewards (unwrap! (map-get? project-rewards { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get owner project)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status project) "operational") ERR-INVALID-STATUS)
    (asserts! (not (get distribution-started rewards)) ERR-INVALID-STATUS)
    
    (map-set project-rewards
      { project-id: project-id }
      (merge rewards { distribution-started: true })
    )
    (ok true)
  )
)

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get backer's contribution to a project
(define-read-only (get-backer-amount (project-id uint) (backer principal))
  (map-get? project-backers { project-id: project-id, backer: backer })
)

;; Get total platform statistics
(define-read-only (get-platform-stats)
  {
    total-projects: (var-get project-counter),
    total-funded: (var-get total-funded)
  }
)

;; Check if project reached funding target
(define-read-only (is-project-funded (project-id uint))
  (let ((project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND)))
    (ok (>= (get raised-amount project) (get target-amount project)))
  )
)

;; Calculate backer's reward share
(define-read-only (calculate-reward-share (project-id uint) (backer principal))
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (backer-data (unwrap! (map-get? project-backers { project-id: project-id, backer: backer }) ERR-PROJECT-NOT-FOUND))
    (rewards (unwrap! (map-get? project-rewards { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    (energy-units (get energy-output project))
    (backer-percentage (/ (* (get amount backer-data) u100) (get raised-amount project)))
  )
    (ok (/ (* energy-units (get tokens-per-unit rewards) backer-percentage) u100))
  )
)