;; title: NeighborGov
;; version: 1.0.0
;; summary: Local democracy contract for transparent community decision-making
;; description: Enables HOA-alternative governance through tokenized neighborhood voting and fund allocation

;; traits
;;

;; token definitions
;; Governance token representing voting power in the neighborhood
(define-fungible-token neighbor-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-invalid-proposal (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-votes (err u106))
(define-constant err-proposal-expired (err u107))
(define-constant err-proposal-not-passed (err u108))
(define-constant err-already-executed (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-insufficient-funds (err u111))

;; Voting parameters
(define-constant voting-period u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant quorum-percentage u20) ;; 20% of members must vote
(define-constant approval-threshold u51) ;; 51% approval needed

;; data vars
;;
(define-data-var total-members uint u0)
(define-data-var proposal-count uint u0)
(define-data-var community-fund uint u0)

;; data maps
;;
;; Track neighborhood members
(define-map members
  principal
  {
    joined-at: uint,
    voting-power: uint,
    is-active: bool
  }
)

;; Track proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 20), ;; "funding", "rule-change", "general"
    amount: uint, ;; For funding proposals
    recipient: (optional principal), ;; For funding proposals
    created-at: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    passed: bool
  }
)

;; Track individual votes
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, voting-power: uint}
)

;; Track member contributions to community fund
(define-map contributions
  principal
  uint
)

;; public functions
;;

;; Join the neighborhood governance
(define-public (join-neighborhood (initial-contribution uint))
  (let
    (
      (sender tx-sender)
    )
    ;; Check if already a member
    (asserts! (is-none (map-get? members sender)) err-already-member)
    ;; Require minimum contribution
    (asserts! (>= initial-contribution u1000000) err-invalid-amount) ;; 1 STX minimum

    ;; Mint governance tokens (1 token per 1 STX contributed)
    (try! (ft-mint? neighbor-token (/ initial-contribution u1000000) sender))

    ;; Add to members map
    (map-set members sender {
      joined-at: stacks-block-height,
      voting-power: (/ initial-contribution u1000000),
      is-active: true
    })

    ;; Update total members
    (var-set total-members (+ (var-get total-members) u1))

    ;; Add to community fund
    (var-set community-fund (+ (var-get community-fund) initial-contribution))

    ;; Track contribution
    (map-set contributions sender initial-contribution)

    (ok true)
  )
)

;; Contribute additional funds to the community
(define-public (contribute-to-fund (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (current-contribution (default-to u0 (map-get? contributions sender)))
    )
    ;; Must be active member
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Mint additional governance tokens
    (try! (ft-mint? neighbor-token (/ amount u1000000) sender))

    ;; Update voting power
    (map-set members sender (merge member-data {
      voting-power: (+ (get voting-power member-data) (/ amount u1000000))
    }))

    ;; Update community fund
    (var-set community-fund (+ (var-get community-fund) amount))

    ;; Update contribution tracking
    (map-set contributions sender (+ current-contribution amount))

    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 20))
  (amount uint)
  (recipient (optional principal))
)
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (new-proposal-id (+ (var-get proposal-count) u1))
    )
    ;; Must be active member
    (asserts! (get is-active member-data) err-not-member)

    ;; Validate funding proposals
    (if (is-eq proposal-type "funding")
      (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-some recipient) err-invalid-proposal)
        (asserts! (<= amount (var-get community-fund)) err-insufficient-funds)
      )
      true
    )

    ;; Create proposal
    (map-set proposals new-proposal-id {
      proposer: sender,
      title: title,
      description: description,
      proposal-type: proposal-type,
      amount: amount,
      recipient: recipient,
      created-at: stacks-block-height,
      end-block: (+ stacks-block-height voting-period),
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      passed: false
    })

    ;; Increment proposal count
    (var-set proposal-count new-proposal-id)

    (ok new-proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (voting-power (get voting-power member-data))
    )
    ;; Must be active member
    (asserts! (get is-active member-data) err-not-member)

    ;; Check if proposal is still active
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

    ;; Check if already voted
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: sender})) err-already-voted)

    ;; Record vote
    (map-set votes {proposal-id: proposal-id, voter: sender} {
      vote: vote-yes,
      voting-power: voting-power
    })

    ;; Update proposal vote counts
    (map-set proposals proposal-id (merge proposal {
      yes-votes: (if vote-yes (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)),
      no-votes: (if vote-yes (get no-votes proposal) (+ (get no-votes proposal) voting-power))
    }))

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-voting-power (get-total-voting-power))
      (quorum-met (>= (* total-votes u100) (* total-voting-power quorum-percentage)))
      (approval-met (>= (* (get yes-votes proposal) u100) (* total-votes approval-threshold)))
    )
    ;; Check voting period ended
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)

    ;; Check not already executed
    (asserts! (not (get executed proposal)) err-already-executed)

    ;; Check quorum and approval
    (asserts! quorum-met err-insufficient-votes)
    (asserts! approval-met err-proposal-not-passed)

    ;; Mark as passed and executed
    (map-set proposals proposal-id (merge proposal {
      executed: true,
      passed: true
    }))

    ;; Execute funding if applicable
    (if (is-eq (get proposal-type proposal) "funding")
      (begin
        (var-set community-fund (- (var-get community-fund) (get amount proposal)))
        ;; In a real implementation, transfer STX to recipient
        ;; This would require the contract to hold STX
        (ok true)
      )
      (ok true)
    )
  )
)

;; Deactivate membership (opt-out)
(define-public (deactivate-membership)
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
    )
    (map-set members sender (merge member-data {
      is-active: false
    }))
    (ok true)
  )
)

;; Reactivate membership
(define-public (reactivate-membership)
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
    )
    (map-set members sender (merge member-data {
      is-active: true
    }))
    (ok true)
  )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get total members
(define-read-only (get-total-members)
  (ok (var-get total-members))
)

;; Get proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get community fund balance
(define-read-only (get-community-fund)
  (ok (var-get community-fund))
)

;; Get member's voting power
(define-read-only (get-voting-power (member principal))
  (match (map-get? members member)
    member-data (ok (get voting-power member-data))
    (ok u0)
  )
)

;; Get member's governance token balance
(define-read-only (get-token-balance (account principal))
  (ok (ft-get-balance neighbor-token account))
)

;; Get member's total contributions
(define-read-only (get-member-contributions (member principal))
  (ok (default-to u0 (map-get? contributions member)))
)

;; Check if proposal has passed quorum and approval thresholds
(define-read-only (check-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (let
        (
          (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
          (total-voting-power (get-total-voting-power))
          (quorum-met (>= (* total-votes u100) (* total-voting-power quorum-percentage)))
          (approval-met (>= (* (get yes-votes proposal) u100) (* total-votes approval-threshold)))
          (voting-ended (> stacks-block-height (get end-block proposal)))
        )
        (ok {
          quorum-met: quorum-met,
          approval-met: approval-met,
          voting-ended: voting-ended,
          can-execute: (and quorum-met approval-met voting-ended (not (get executed proposal)))
        })
      )
    (err err-invalid-proposal)
  )
)

;; private functions
;;

;; Calculate total voting power across all active members
(define-private (get-total-voting-power)
  ;; This is a simplified version - in production you'd iterate through all members
  ;; For now, we estimate based on total supply of governance tokens
  (ft-get-supply neighbor-token)
)
