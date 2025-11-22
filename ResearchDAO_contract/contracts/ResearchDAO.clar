;; title: ResearchDAO
;; version: 1.0.0
;; summary: On-chain voting platform for research publication decisions and conference presentation selection
;; description: Multi-reviewer consensus and delegation support for academic research governance

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-insufficient-votes (err u108))
(define-constant err-cannot-delegate-to-self (err u109))

;; Proposal types
(define-constant proposal-type-publication u1)
(define-constant proposal-type-presentation u2)

;; Vote options
(define-constant vote-accept u1)
(define-constant vote-reject u2)
(define-constant vote-abstain u3)

;; data vars
(define-data-var proposal-nonce uint u0)

;; data maps

;; Proposals: stores research proposals for voting
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 256),
        description: (string-utf8 1024),
        proposer: principal,
        proposal-type: uint,
        created-at: uint,
        voting-end-block: uint,
        min-reviewers: uint,
        is-active: bool,
        total-votes: uint,
        accept-votes: uint,
        reject-votes: uint,
        abstain-votes: uint,
        finalized: bool,
        result: (optional bool)
    }
)

;; Reviewers: tracks authorized reviewers
(define-map reviewers
    { reviewer: principal }
    {
        is-active: bool,
        total-reviews: uint,
        joined-at: uint
    }
)

;; Votes: tracks individual votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: uint,
        voted-at: uint,
        weight: uint
    }
)

;; Delegations: allows reviewers to delegate their voting power
(define-map delegations
    { delegator: principal, proposal-id: uint }
    {
        delegate: principal,
        delegated-at: uint
    }
)

;; Vote weights: custom voting weights for reviewers (default is 1)
(define-map vote-weights
    { reviewer: principal }
    { weight: uint }
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get reviewer info
(define-read-only (get-reviewer (reviewer principal))
    (map-get? reviewers { reviewer: reviewer })
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get delegation details
(define-read-only (get-delegation (delegator principal) (proposal-id uint))
    (map-get? delegations { delegator: delegator, proposal-id: proposal-id })
)

;; Get vote weight for a reviewer
(define-read-only (get-vote-weight (reviewer principal))
    (default-to { weight: u1 } (map-get? vote-weights { reviewer: reviewer }))
)

;; Check if a user is an active reviewer
(define-read-only (is-active-reviewer (reviewer principal))
    (match (map-get? reviewers { reviewer: reviewer })
        reviewer-data (get is-active reviewer-data)
        false
    )
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (and
            (get is-active proposal)
            (< burn-block-height (get voting-end-block proposal))
            (not (get finalized proposal))
        )
        false
    )
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (var-get proposal-nonce)
)

;; public functions

;; Add a new reviewer (owner only)
(define-public (add-reviewer (new-reviewer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? reviewers { reviewer: new-reviewer })) err-already-exists)
        (ok (map-set reviewers
            { reviewer: new-reviewer }
            {
                is-active: true,
                total-reviews: u0,
                joined-at: burn-block-height
            }
        ))
    )
)

;; Remove/deactivate a reviewer (owner only)
(define-public (remove-reviewer (reviewer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? reviewers { reviewer: reviewer })) err-not-found)
        (ok (map-set reviewers
            { reviewer: reviewer }
            (merge (unwrap-panic (map-get? reviewers { reviewer: reviewer }))
                { is-active: false }
            )
        ))
    )
)

;; Set vote weight for a reviewer (owner only)
(define-public (set-vote-weight (reviewer principal) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> weight u0) err-invalid-params)
        (asserts! (is-some (map-get? reviewers { reviewer: reviewer })) err-not-found)
        (ok (map-set vote-weights
            { reviewer: reviewer }
            { weight: weight }
        ))
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (proposal-type uint)
    (voting-duration uint)
    (min-reviewers uint)
)
    (let
        (
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (is-active-reviewer tx-sender) err-unauthorized)
        (asserts! (or (is-eq proposal-type proposal-type-publication)
                     (is-eq proposal-type proposal-type-presentation))
                 err-invalid-params)
        (asserts! (> voting-duration u0) err-invalid-params)
        (asserts! (> min-reviewers u0) err-invalid-params)

        (map-set proposals
            { proposal-id: proposal-id }
            {
                title: title,
                description: description,
                proposer: tx-sender,
                proposal-type: proposal-type,
                created-at: burn-block-height,
                voting-end-block: (+ burn-block-height voting-duration),
                min-reviewers: min-reviewers,
                is-active: true,
                total-votes: u0,
                accept-votes: u0,
                reject-votes: u0,
                abstain-votes: u0,
                finalized: false,
                result: none
            }
        )

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-choice uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (voter-weight (get weight (get-vote-weight tx-sender)))
        )
        (asserts! (is-active-reviewer tx-sender) err-unauthorized)
        (asserts! (is-voting-active proposal-id) err-voting-closed)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
        (asserts! (or (is-eq vote-choice vote-accept)
                     (is-eq vote-choice vote-reject)
                     (is-eq vote-choice vote-abstain))
                 err-invalid-params)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote: vote-choice,
                voted-at: burn-block-height,
                weight: voter-weight
            }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                total-votes: (+ (get total-votes proposal) voter-weight),
                accept-votes: (if (is-eq vote-choice vote-accept)
                    (+ (get accept-votes proposal) voter-weight)
                    (get accept-votes proposal)
                ),
                reject-votes: (if (is-eq vote-choice vote-reject)
                    (+ (get reject-votes proposal) voter-weight)
                    (get reject-votes proposal)
                ),
                abstain-votes: (if (is-eq vote-choice vote-abstain)
                    (+ (get abstain-votes proposal) voter-weight)
                    (get abstain-votes proposal)
                )
            })
        )

        ;; Update reviewer stats
        (map-set reviewers
            { reviewer: tx-sender }
            (merge (unwrap-panic (map-get? reviewers { reviewer: tx-sender }))
                { total-reviews: (+ (get total-reviews (unwrap-panic (map-get? reviewers { reviewer: tx-sender }))) u1) }
            )
        )

        (ok true)
    )
)

;; Delegate voting power to another reviewer for a specific proposal
(define-public (delegate-vote (proposal-id uint) (delegate principal))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (is-active-reviewer tx-sender) err-unauthorized)
        (asserts! (is-active-reviewer delegate) err-unauthorized)
        (asserts! (not (is-eq tx-sender delegate)) err-cannot-delegate-to-self)
        (asserts! (is-voting-active proposal-id) err-voting-closed)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

        (ok (map-set delegations
            { delegator: tx-sender, proposal-id: proposal-id }
            {
                delegate: delegate,
                delegated-at: burn-block-height
            }
        ))
    )
)

;; Cast vote on behalf of delegators
(define-public (cast-delegated-vote (proposal-id uint) (vote-choice uint) (delegator principal))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (delegation (unwrap! (map-get? delegations { delegator: delegator, proposal-id: proposal-id }) err-not-found))
            (delegator-weight (get weight (get-vote-weight delegator)))
        )
        (asserts! (is-active-reviewer tx-sender) err-unauthorized)
        (asserts! (is-eq tx-sender (get delegate delegation)) err-unauthorized)
        (asserts! (is-voting-active proposal-id) err-voting-closed)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: delegator })) err-already-voted)
        (asserts! (or (is-eq vote-choice vote-accept)
                     (is-eq vote-choice vote-reject)
                     (is-eq vote-choice vote-abstain))
                 err-invalid-params)

        ;; Record the vote for delegator
        (map-set votes
            { proposal-id: proposal-id, voter: delegator }
            {
                vote: vote-choice,
                voted-at: burn-block-height,
                weight: delegator-weight
            }
        )

        ;; Update proposal vote counts
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                total-votes: (+ (get total-votes proposal) delegator-weight),
                accept-votes: (if (is-eq vote-choice vote-accept)
                    (+ (get accept-votes proposal) delegator-weight)
                    (get accept-votes proposal)
                ),
                reject-votes: (if (is-eq vote-choice vote-reject)
                    (+ (get reject-votes proposal) delegator-weight)
                    (get reject-votes proposal)
                ),
                abstain-votes: (if (is-eq vote-choice vote-abstain)
                    (+ (get abstain-votes proposal) delegator-weight)
                    (get abstain-votes proposal)
                )
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (voting-ended (>= burn-block-height (get voting-end-block proposal)))
            (min-votes-met (>= (get total-votes proposal) (get min-reviewers proposal)))
            (accepted (> (get accept-votes proposal) (get reject-votes proposal)))
        )
        (asserts! voting-ended err-voting-active)
        (asserts! (not (get finalized proposal)) err-already-exists)
        (asserts! min-votes-met err-insufficient-votes)

        (ok (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                finalized: true,
                result: (some accepted)
            })
        ))
    )
)

;; Cancel a proposal (owner or proposer only, before voting ends)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner)
                     (is-eq tx-sender (get proposer proposal)))
                 err-unauthorized)
        (asserts! (not (get finalized proposal)) err-already-exists)

        (ok (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                is-active: false,
                finalized: true,
                result: none
            })
        ))
    )
)
