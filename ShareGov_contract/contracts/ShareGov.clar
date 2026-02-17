;; title: ShareGov
;; version: 1.0.0
;; summary: Corporate governance protocol with token-weighted voting and multi-sig execution
;; description: A decentralized governance system for corporate shareholders with token-weighted voting,
;;              proposal creation, multi-signature execution, and resolution management

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-proposal-not-passed (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-invalid-params (err u108))
(define-constant err-already-signed (err u109))
(define-constant err-insufficient-signatures (err u110))

;; Proposal status constants
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-executed u4)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming ~10 min/block)
(define-data-var quorum-percentage uint u30) ;; 30% of total tokens
(define-data-var approval-threshold uint u51) ;; 51% of votes cast
(define-data-var required-signatures uint u3) ;; Required signatures for execution

;; data maps
;;

;; Token balances for shareholders
(define-map token-balances principal uint)

;; Total token supply
(define-data-var total-supply uint u0)

;; Proposal structure
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    executed: bool,
    execution-data: (optional (buff 2048))
  }
)

;; Track votes per proposal per voter
(define-map proposal-votes
  {proposal-id: uint, voter: principal}
  {vote: bool, weight: uint}
)

;; Multi-sig signers
(define-map authorized-signers principal bool)

;; Proposal signatures for execution
(define-map proposal-signatures
  {proposal-id: uint, signer: principal}
  bool
)

;; Track signature count per proposal
(define-map signature-count uint uint)

;; public functions
;;

;; Initialize token distribution (only contract owner)
(define-public (mint-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-params)
    (let
      (
        (current-balance (default-to u0 (map-get? token-balances recipient)))
      )
      (map-set token-balances recipient (+ current-balance amount))
      (var-set total-supply (+ (var-get total-supply) amount))
      (ok true)
    )
  )
)

;; Transfer tokens between shareholders
(define-public (transfer-tokens (recipient principal) (amount uint))
  (let
    (
      (sender-balance (default-to u0 (map-get? token-balances tx-sender)))
    )
    (asserts! (>= sender-balance amount) err-insufficient-votes)
    (asserts! (> amount u0) err-invalid-params)
    (map-set token-balances tx-sender (- sender-balance amount))
    (map-set token-balances
      recipient
      (+ (default-to u0 (map-get? token-balances recipient)) amount)
    )
    (ok true)
  )
)

;; Add or remove authorized signers (only owner)
(define-public (set-authorized-signer (signer principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-signers signer authorized)
    (ok true)
  )
)

;; Update governance parameters (only owner)
(define-public (set-voting-period (blocks uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> blocks u0) err-invalid-params)
    (var-set voting-period blocks)
    (ok true)
  )
)

(define-public (set-quorum-percentage (percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= percentage u100) err-invalid-params)
    (var-set quorum-percentage percentage)
    (ok true)
  )
)

(define-public (set-approval-threshold (threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= threshold u100) err-invalid-params)
    (var-set approval-threshold threshold)
    (ok true)
  )
)

(define-public (set-required-signatures (count uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> count u0) err-invalid-params)
    (var-set required-signatures count)
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 256))
  (description (string-utf8 1024))
  (execution-data (optional (buff 2048)))
)
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (proposer-balance (default-to u0 (map-get? token-balances tx-sender)))
    )
    (asserts! (> proposer-balance u0) err-unauthorized)
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height (var-get voting-period)),
        votes-for: u0,
        votes-against: u0,
        status: status-active,
        executed: false,
        execution-data: execution-data
      }
    )
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter-balance (default-to u0 (map-get? token-balances tx-sender)))
      (existing-vote (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender}))
    )
    (asserts! (> voter-balance u0) err-unauthorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-eq (get status proposal) status-active) err-proposal-not-active)
    (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-not-active)

    ;; Record vote
    (map-set proposal-votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote-for, weight: voter-balance}
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) voter-balance)})
      )
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) voter-balance)})
      )
    )
    (ok true)
  )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (total-tokens (var-get total-supply))
      (quorum-required (/ (* total-tokens (var-get quorum-percentage)) u100))
      (approval-required (/ (* total-votes (var-get approval-threshold)) u100))
    )
    (asserts! (is-eq (get status proposal) status-active) err-proposal-not-active)
    (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-not-active)

    ;; Check if quorum met and proposal passed
    (if (and
          (>= total-votes quorum-required)
          (>= (get votes-for proposal) approval-required)
        )
      ;; Proposal passed
      (begin
        (map-set proposals proposal-id (merge proposal {status: status-passed}))
        (ok status-passed)
      )
      ;; Proposal rejected
      (begin
        (map-set proposals proposal-id (merge proposal {status: status-rejected}))
        (ok status-rejected)
      )
    )
  )
)

;; Sign a passed proposal for execution (multi-sig)
(define-public (sign-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (is-authorized (default-to false (map-get? authorized-signers tx-sender)))
      (already-signed (default-to false
        (map-get? proposal-signatures {proposal-id: proposal-id, signer: tx-sender})
      ))
      (current-signatures (default-to u0 (map-get? signature-count proposal-id)))
    )
    (asserts! is-authorized err-unauthorized)
    (asserts! (is-eq (get status proposal) status-passed) err-proposal-not-passed)
    (asserts! (not already-signed) err-already-signed)
    (asserts! (not (get executed proposal)) err-already-executed)

    ;; Record signature
    (map-set proposal-signatures
      {proposal-id: proposal-id, signer: tx-sender}
      true
    )
    (map-set signature-count proposal-id (+ current-signatures u1))
    (ok true)
  )
)

;; Execute a passed proposal with sufficient signatures
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (signatures (default-to u0 (map-get? signature-count proposal-id)))
    )
    (asserts! (is-eq (get status proposal) status-passed) err-proposal-not-passed)
    (asserts! (not (get executed proposal)) err-already-executed)
    (asserts! (>= signatures (var-get required-signatures)) err-insufficient-signatures)

    ;; Mark as executed and update status
    (map-set proposals proposal-id
      (merge proposal {executed: true, status: status-executed})
    )
    (ok true)
  )
)

;; read only functions
;;

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (default-to u0 (map-get? token-balances account)))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get proposal vote
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? proposal-votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Check if address is authorized signer
(define-read-only (is-authorized-signer (signer principal))
  (ok (default-to false (map-get? authorized-signers signer)))
)

;; Get signature count for proposal
(define-read-only (get-signature-count (proposal-id uint))
  (ok (default-to u0 (map-get? signature-count proposal-id)))
)

;; Check if signer has signed proposal
(define-read-only (has-signed (proposal-id uint) (signer principal))
  (ok (default-to false
    (map-get? proposal-signatures {proposal-id: proposal-id, signer: signer})
  ))
)

;; Get governance parameters
(define-read-only (get-governance-params)
  (ok {
    voting-period: (var-get voting-period),
    quorum-percentage: (var-get quorum-percentage),
    approval-threshold: (var-get approval-threshold),
    required-signatures: (var-get required-signatures)
  })
)

;; private functions
;;
