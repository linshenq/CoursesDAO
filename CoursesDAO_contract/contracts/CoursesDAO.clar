;; title: CoursesDAO
;; version: 1.0.0
;; summary: Educational voting platform for course content selection and academic standards governance
;; description: Enables student-faculty collaboration through democratic voting on curriculum evolution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-invalid-role (err u105))
(define-constant err-proposal-exists (err u106))
(define-constant err-invalid-duration (err u107))
(define-constant err-member-not-found (err u108))

;; Proposal status constants
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-expired u4)

;; Role constants
(define-constant role-student u1)
(define-constant role-faculty u2)
(define-constant role-admin u3)

;; Voting thresholds (percentage * 100, e.g., 5000 = 50%)
(define-constant student-threshold u5000) ;; 50% student approval
(define-constant faculty-threshold u6000) ;; 60% faculty approval

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var total-students uint u0)
(define-data-var total-faculty uint u0)

;; Data Maps

;; Member registry with roles and voting power
(define-map members
  principal
  {
    role: uint,
    voting-power: uint,
    joined-at: uint,
    active: bool
  }
)

;; Course proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    course-type: (string-ascii 50), ;; "new-course", "curriculum-update", "standard-change"
    status: uint,
    student-yes: uint,
    student-no: uint,
    faculty-yes: uint,
    faculty-no: uint,
    created-at: uint,
    voting-ends-at: uint,
    executed: bool
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Track member voting history
(define-map member-vote-count
  principal
  uint
)

;; Private Functions

;; Calculate if proposal has reached required thresholds
(define-private (calculate-proposal-result (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) false))
      (student-total-votes (+ (get student-yes proposal) (get student-no proposal)))
      (faculty-total-votes (+ (get faculty-yes proposal) (get faculty-no proposal)))
      (student-approval (if (> student-total-votes u0)
        (/ (* (get student-yes proposal) u10000) student-total-votes)
        u0))
      (faculty-approval (if (> faculty-total-votes u0)
        (/ (* (get faculty-yes proposal) u10000) faculty-total-votes)
        u0))
    )
    (and
      (>= student-approval student-threshold)
      (>= faculty-approval faculty-threshold)
    )
  )
)

;; Read-Only Functions

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get member vote count
(define-read-only (get-member-vote-count (member principal))
  (default-to u0 (map-get? member-vote-count member))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
  (var-get proposal-nonce)
)

;; Get total member counts
(define-read-only (get-member-counts)
  {
    students: (var-get total-students),
    faculty: (var-get total-faculty)
  }
)

;; Check if a proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
  (calculate-proposal-result proposal-id)
)

;; Get proposal results summary
(define-read-only (get-proposal-results (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) (err err-proposal-not-found)))
      (student-total-votes (+ (get student-yes proposal) (get student-no proposal)))
      (faculty-total-votes (+ (get faculty-yes proposal) (get faculty-no proposal)))
      (student-approval (if (> student-total-votes u0)
        (/ (* (get student-yes proposal) u10000) student-total-votes)
        u0))
      (faculty-approval (if (> faculty-total-votes u0)
        (/ (* (get faculty-yes proposal) u10000) faculty-total-votes)
        u0))
    )
    (ok {
      student-yes: (get student-yes proposal),
      student-no: (get student-no proposal),
      faculty-yes: (get faculty-yes proposal),
      faculty-no: (get faculty-no proposal),
      student-approval: student-approval,
      faculty-approval: faculty-approval,
      passed: (calculate-proposal-result proposal-id),
      status: (get status proposal)
    })
  )
)

;; Public Functions

;; Register a new member (owner/admin only)
(define-public (register-member (member principal) (member-role uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq member-role role-student)
                  (is-eq member-role role-faculty)
                  (is-eq member-role role-admin)) err-invalid-role)

    ;; Increment counters based on role
    (if (is-eq member-role role-student)
      (var-set total-students (+ (var-get total-students) u1))
      (if (is-eq member-role role-faculty)
        (var-set total-faculty (+ (var-get total-faculty) u1))
        true
      )
    )

    (map-set members member {
      role: member-role,
      voting-power: (if (is-eq member-role role-faculty) u2 u1), ;; Faculty gets 2x voting power
      joined-at: stacks-block-height,
      active: true
    })
    (ok true)
  )
)

;; Update member status
(define-public (update-member-status (member principal) (active bool))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-member-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set members member (merge member-data { active: active }))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (course-type (string-ascii 50))
  (voting-duration uint))
  (let
    (
      (proposer-data (unwrap! (map-get? members tx-sender) err-not-authorized))
      (new-proposal-id (var-get proposal-nonce))
    )
    ;; Verify member is active
    (asserts! (get active proposer-data) err-not-authorized)

    ;; Verify reasonable voting duration (between 144 blocks ~1 day and 4320 blocks ~30 days)
    (asserts! (and (>= voting-duration u144) (<= voting-duration u4320)) err-invalid-duration)

    ;; Create proposal
    (map-set proposals new-proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      course-type: course-type,
      status: status-active,
      student-yes: u0,
      student-no: u0,
      faculty-yes: u0,
      faculty-no: u0,
      created-at: stacks-block-height,
      voting-ends-at: (+ stacks-block-height voting-duration),
      executed: false
    })

    ;; Increment nonce
    (var-set proposal-nonce (+ new-proposal-id u1))

    (ok new-proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (voter-data (unwrap! (map-get? members tx-sender) err-not-authorized))
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
      (voter-role (get role voter-data))
      (voting-power (get voting-power voter-data))
    )
    ;; Verify voter is active
    (asserts! (get active voter-data) err-not-authorized)

    ;; Verify proposal is still active
    (asserts! (is-eq (get status proposal) status-active) err-voting-closed)
    (asserts! (< stacks-block-height (get voting-ends-at proposal)) err-voting-closed)

    ;; Verify hasn't voted already
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, voted-at: stacks-block-height }
    )

    ;; Update vote count for member
    (map-set member-vote-count tx-sender
      (+ (get-member-vote-count tx-sender) u1))

    ;; Update proposal vote counts based on role
    (if (is-eq voter-role role-student)
      (map-set proposals proposal-id
        (merge proposal {
          student-yes: (if vote-yes (+ (get student-yes proposal) voting-power) (get student-yes proposal)),
          student-no: (if vote-yes (get student-no proposal) (+ (get student-no proposal) voting-power))
        })
      )
      (if (is-eq voter-role role-faculty)
        (map-set proposals proposal-id
          (merge proposal {
            faculty-yes: (if vote-yes (+ (get faculty-yes proposal) voting-power) (get faculty-yes proposal)),
            faculty-no: (if vote-yes (get faculty-no proposal) (+ (get faculty-no proposal) voting-power))
          })
        )
        ;; Admin votes count as both student and faculty
        (map-set proposals proposal-id
          (merge proposal {
            student-yes: (if vote-yes (+ (get student-yes proposal) voting-power) (get student-yes proposal)),
            student-no: (if vote-yes (get student-no proposal) (+ (get student-no proposal) voting-power)),
            faculty-yes: (if vote-yes (+ (get faculty-yes proposal) voting-power) (get faculty-yes proposal)),
            faculty-no: (if vote-yes (get faculty-no proposal) (+ (get faculty-no proposal) voting-power))
          })
        )
      )
    )

    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    ;; Verify voting period has ended
    (asserts! (>= stacks-block-height (get voting-ends-at proposal)) err-voting-closed)

    ;; Verify proposal is still in active status
    (asserts! (is-eq (get status proposal) status-active) err-voting-closed)

    ;; Calculate result and update status
    (let
      (
        (passed (calculate-proposal-result proposal-id))
        (new-status (if passed status-passed status-rejected))
      )
      (map-set proposals proposal-id
        (merge proposal {
          status: new-status,
          executed: true
        })
      )
      (ok { passed: passed, status: new-status })
    )
  )
)

;; Initialize contract (can only be called once by owner)
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    ;; Register contract owner as admin
    (try! (register-member contract-owner role-admin))

    (ok true)
  )
)
