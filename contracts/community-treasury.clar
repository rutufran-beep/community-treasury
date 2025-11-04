;; Community Treasury Smart Contract
;; A democratic treasury management system for local communities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-initialized (err u101))
(define-constant err-already-initialized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-not-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-vote (err u108))
(define-constant err-proposal-not-approved (err u109))
(define-constant err-proposal-already-executed (err u110))
(define-constant err-insufficient-treasury (err u111))
(define-constant err-invalid-amount (err u112))
(define-constant err-transfer-failed (err u113))
(define-constant err-invalid-threshold (err u114))
(define-constant err-no-voting-power (err u115))

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var is-initialized bool false)
(define-data-var voting-threshold uint u60) ;; 60% approval required
(define-data-var proposal-counter uint u0)
(define-data-var voting-period uint u144) ;; Approximately 24 hours in blocks

;; Data Maps
(define-map governance-tokens principal uint)
(define-map proposals
  uint
  {
    proposer: principal,
    beneficiary: principal,
    amount: uint,
    description: (string-ascii 256),
    yes-votes: uint,
    no-votes: uint,
    status: (string-ascii 20),
    created-at: uint,
    voting-deadline: uint
  }
)
(define-map proposal-votes {proposal-id: uint, voter: principal} bool)
(define-map citizen-active-proposals principal uint)

;; Private Functions

(define-private (calculate-vote-weight (voter principal))
  (default-to u0 (map-get? governance-tokens voter))
)

(define-private (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes {proposal-id: proposal-id, voter: voter}))
)

(define-private (get-current-block)
  stacks-block-height
)

(define-private (is-proposal-expired (deadline uint))
  (> (get-current-block) deadline)
)

(define-private (calculate-approval-rate (yes-votes uint) (no-votes uint))
  (let
    (
      (total-votes (+ yes-votes no-votes))
    )
    (if (is-eq total-votes u0)
      u0
      (/ (* yes-votes u100) total-votes)
    )
  )
)

(define-private (is-proposal-approved (yes-votes uint) (no-votes uint))
  (let
    (
      (approval-rate (calculate-approval-rate yes-votes no-votes))
      (threshold (var-get voting-threshold))
    )
    (>= approval-rate threshold)
  )
)

(define-private (update-proposal-status (proposal-id uint) (new-status (string-ascii 20)))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (ok (map-set proposals proposal-id (merge proposal {status: new-status})))
  )
)

;; Read-Only Functions

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-governance-balance (citizen principal))
  (ok (default-to u0 (map-get? governance-tokens citizen)))
)

(define-read-only (get-voting-threshold)
  (ok (var-get voting-threshold))
)

(define-read-only (get-proposal-details (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-vote-status (proposal-id uint) (voter principal))
  (ok (has-voted proposal-id voter))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

(define-read-only (get-vote-weight (voter principal))
  (ok (calculate-vote-weight voter))
)

(define-read-only (check-proposal-approved (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
    )
    (ok (is-proposal-approved yes-votes no-votes))
  )
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

(define-read-only (get-active-proposals (citizen principal))
  (ok (default-to u0 (map-get? citizen-active-proposals citizen)))
)

;; Public Functions

(define-public (initialize-treasury (initial-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get is-initialized)) err-already-initialized)
    (asserts! (and (> initial-threshold u0) (<= initial-threshold u100)) err-invalid-threshold)
    (var-set is-initialized true)
    (var-set voting-threshold initial-threshold)
    (ok true)
  )
)

(define-public (mint-governance-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (default-to u0 (map-get? governance-tokens recipient)))
        (new-balance (+ current-balance amount))
      )
      (map-set governance-tokens recipient new-balance)
      (ok new-balance)
    )
  )
)

(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (create-proposal (beneficiary principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-block (get-current-block))
      (deadline (+ current-block (var-get voting-period)))
      (voter-balance (calculate-vote-weight tx-sender))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> voter-balance u0) err-no-voting-power)
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        beneficiary: beneficiary,
        amount: amount,
        description: description,
        yes-votes: u0,
        no-votes: u0,
        status: "active",
        created-at: current-block,
        voting-deadline: deadline
      }
    )
    (var-set proposal-counter proposal-id)
    (let
      (
        (current-active (default-to u0 (map-get? citizen-active-proposals tx-sender)))
      )
      (map-set citizen-active-proposals tx-sender (+ current-active u1))
    )
    (ok proposal-id)
  )
)

(define-public (cast-vote (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-weight (calculate-vote-weight tx-sender))
      (current-block (get-current-block))
      (deadline (get voting-deadline proposal))
      (status (get status proposal))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> voter-weight u0) err-no-voting-power)
    (asserts! (is-eq status "active") err-proposal-not-active)
    (asserts! (not (is-proposal-expired deadline)) err-proposal-expired)
    (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
    (map-set proposal-votes {proposal-id: proposal-id, voter: tx-sender} true)
    (if vote-yes
      (map-set proposals proposal-id
        (merge proposal {yes-votes: (+ (get yes-votes proposal) voter-weight)})
      )
      (map-set proposals proposal-id
        (merge proposal {no-votes: (+ (get no-votes proposal) voter-weight)})
      )
    )
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (amount (get amount proposal))
      (beneficiary (get beneficiary proposal))
      (status (get status proposal))
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
      (current-treasury (var-get treasury-balance))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (is-eq status "active") err-proposal-already-executed)
    (asserts! (is-proposal-approved yes-votes no-votes) err-proposal-not-approved)
    (asserts! (>= current-treasury amount) err-insufficient-treasury)
    (try! (as-contract (stx-transfer? amount tx-sender beneficiary)))
    (var-set treasury-balance (- current-treasury amount))
    (try! (update-proposal-status proposal-id "executed"))
    (ok true)
  )
)

(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (proposer (get proposer proposal))
      (status (get status proposal))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (or (is-eq tx-sender proposer) (is-eq tx-sender contract-owner)) err-owner-only)
    (asserts! (is-eq status "active") err-proposal-not-active)
    (try! (update-proposal-status proposal-id "cancelled"))
    (ok true)
  )
)

(define-public (update-voting-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-threshold)
    (var-set voting-threshold new-threshold)
    (ok true)
  )
)

(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> new-period u0) err-invalid-amount)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (finalize-expired-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (deadline (get voting-deadline proposal))
      (status (get status proposal))
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (is-eq status "active") err-proposal-not-active)
    (asserts! (is-proposal-expired deadline) err-proposal-not-active)
    (if (is-proposal-approved yes-votes no-votes)
      (try! (update-proposal-status proposal-id "approved"))
      (try! (update-proposal-status proposal-id "rejected"))
    )
    (ok true)
  )
)

(define-public (batch-mint-tokens (recipients (list 10 {recipient: principal, amount: uint})))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get is-initialized) err-not-initialized)
    (ok (map batch-mint-helper recipients))
  )
)

(define-private (batch-mint-helper (data {recipient: principal, amount: uint}))
  (let
    (
      (recipient (get recipient data))
      (amount (get amount data))
      (current-balance (default-to u0 (map-get? governance-tokens recipient)))
      (new-balance (+ current-balance amount))
    )
    (map-set governance-tokens recipient new-balance)
    new-balance
  )
)

(define-public (delegate-voting-power (delegate principal) (amount uint))
  (let
    (
      (delegator-balance (calculate-vote-weight tx-sender))
      (delegate-balance (calculate-vote-weight delegate))
    )
    (asserts! (var-get is-initialized) err-not-initialized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= delegator-balance amount) err-insufficient-balance)
    (map-set governance-tokens tx-sender (- delegator-balance amount))
    (map-set governance-tokens delegate (+ delegate-balance amount))
    (ok true)
  )
)

;; title: community-treasury
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

