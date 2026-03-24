;; PropGate - An on-chain proposal submission and fee management protocol

;; Data storage

;; Proposal queue registry
(define-map proposal-queue
    { proposal-id: uint }
    {
        proposer: principal,
        proposal-title: (string-utf8 100),
        proposal-body: (string-utf8 500),
        content-hash: (buff 32),
        submitted-block: uint,
        submission-fee: uint,
        deliberation-days: uint,
        proposal-open: bool
    }
)

;; Reviewer weight per proposal
(define-map reviewer-weights
    { proposal-id: uint, reviewer: principal }
    { weight-bps: uint }
)

;; Fee payment records
(define-map fee-payments
    { proposal-id: uint, payer: principal }
    {
        payment-expiry: uint,
        submission-tier: (string-utf8 20),
        fee-amount: uint
    }
)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Errors
(define-constant ERR-PROPOSER-ONLY u1)
(define-constant ERR-PROPOSAL-DUPLICATE u2)
(define-constant ERR-PROPOSAL-MISSING u3)
(define-constant ERR-INVALID-INPUT u4)
(define-constant ERR-QUEUE-CLOSED u5)
(define-constant ERR-FEE-PAYMENT-FAIL u6)
(define-constant ERR-WEIGHT-OVERFLOW u7)
(define-constant ERR-FEE-NOT-SET u8)
(define-constant ERR-DELIBERATION-ZERO u9)
(define-constant ERR-PROPOSAL-ID-OOB u10)
(define-constant ERR-REVIEWER-NULL u11)

;; Read-only

(define-read-only (read-proposal (proposal-id uint))
    (match (map-get? proposal-queue { proposal-id: proposal-id })
        proposal (ok proposal)
        (err ERR-PROPOSAL-MISSING)
    )
)

(define-read-only (read-fee-payment (proposal-id uint) (payer principal))
    (match (map-get? fee-payments { proposal-id: proposal-id, payer: payer })
        record (ok record)
        (err ERR-PROPOSAL-MISSING)
    )
)

(define-read-only (read-reviewer-weight (proposal-id uint) (reviewer principal))
    (match (map-get? reviewer-weights { proposal-id: proposal-id, reviewer: reviewer })
        weight (ok weight)
        (err ERR-PROPOSAL-MISSING)
    )
)

(define-read-only (payment-still-valid (proposal-id uint) (payer principal))
    (match (map-get? fee-payments { proposal-id: proposal-id, payer: payer })
        record (< block-height (get payment-expiry record))
        false
    )
)

(define-read-only (proposal-count)
    (var-get proposal-counter)
)

(define-read-only (proposal-id-valid (proposal-id uint))
    (and
        (>= proposal-id u1)
        (<= proposal-id (var-get proposal-counter))
    )
)

;; Public

;; Submit a new proposal with fee
(define-public (submit-proposal
    (proposal-title (string-utf8 100))
    (proposal-body (string-utf8 500))
    (content-hash (buff 32))
    (submission-fee uint)
    (deliberation-days uint))

    (let
        ((proposal-id (+ (var-get proposal-counter) u1)))

        (asserts! (> submission-fee u0) (err ERR-FEE-NOT-SET))
        (asserts! (> deliberation-days u0) (err ERR-DELIBERATION-ZERO))

        (map-set proposal-queue
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                proposal-title: proposal-title,
                proposal-body: proposal-body,
                content-hash: content-hash,
                submitted-block: block-height,
                submission-fee: submission-fee,
                deliberation-days: deliberation-days,
                proposal-open: true
            }
        )

        (map-set reviewer-weights
            { proposal-id: proposal-id, reviewer: tx-sender }
            { weight-bps: u10000 }
        )

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Assign reviewer weight
(define-public (assign-reviewer-weight (proposal-id uint) (reviewer principal) (weight-bps uint))
    (begin
        (asserts! (proposal-id-valid proposal-id) (err ERR-PROPOSAL-ID-OOB))
        (asserts! (not (is-eq reviewer 'SP000000000000000000002Q6VF78)) (err ERR-REVIEWER-NULL))

        (let
            ((proposal (unwrap! (map-get? proposal-queue { proposal-id: proposal-id }) (err ERR-PROPOSAL-MISSING))))

            (asserts! (is-eq tx-sender (get proposer proposal)) (err ERR-PROPOSER-ONLY))
            (asserts! (<= weight-bps u10000) (err ERR-WEIGHT-OVERFLOW))

            (map-set reviewer-weights
                { proposal-id: proposal-id, reviewer: reviewer }
                { weight-bps: weight-bps }
            )

            (ok true)
        )
    )
)

;; Pay submission fee to access proposal
(define-public (pay-submission-fee (proposal-id uint) (submission-tier (string-utf8 20)))
    (begin
        (asserts! (proposal-id-valid proposal-id) (err ERR-PROPOSAL-ID-OOB))

        (let
            ((proposal (unwrap! (map-get? proposal-queue { proposal-id: proposal-id }) (err ERR-PROPOSAL-MISSING)))
             (fee (get submission-fee proposal))
             (days (get deliberation-days proposal))
             (proposer (get proposer proposal))
             (is-open (get proposal-open proposal))
             (expiry-block (+ block-height (* days u144))))

            (asserts! is-open (err ERR-QUEUE-CLOSED))

            (map-set fee-payments
                { proposal-id: proposal-id, payer: tx-sender }
                {
                    payment-expiry: expiry-block,
                    submission-tier: submission-tier,
                    fee-amount: fee
                }
            )

            (unwrap! (stx-transfer? fee tx-sender proposer) (err ERR-FEE-PAYMENT-FAIL))

            (ok true)
        )
    )
)

;; Distribute collected fees to reviewers
(define-public (distribute-fee-pool (proposal-id uint) (distribution-amount uint))
    (begin
        (asserts! (proposal-id-valid proposal-id) (err ERR-PROPOSAL-ID-OOB))

        (let
            ((proposal (unwrap! (map-get? proposal-queue { proposal-id: proposal-id }) (err ERR-PROPOSAL-MISSING))))

            (asserts! (is-eq tx-sender (get proposer proposal)) (err ERR-PROPOSER-ONLY))

            (ok true)
        )
    )
)

;; Amend proposal metadata
(define-public (amend-proposal
    (proposal-id uint)
    (proposal-title (string-utf8 100))
    (proposal-body (string-utf8 500))
    (submission-fee uint)
    (deliberation-days uint)
    (proposal-open bool))

    (begin
        (asserts! (proposal-id-valid proposal-id) (err ERR-PROPOSAL-ID-OOB))
        (asserts! (> submission-fee u0) (err ERR-FEE-NOT-SET))
        (asserts! (> deliberation-days u0) (err ERR-DELIBERATION-ZERO))

        (let
            ((proposal (unwrap! (map-get? proposal-queue { proposal-id: proposal-id }) (err ERR-PROPOSAL-MISSING))))

            (asserts! (is-eq tx-sender (get proposer proposal)) (err ERR-PROPOSER-ONLY))

            (map-set proposal-queue
                { proposal-id: proposal-id }
                (merge proposal
                    {
                        proposal-title: proposal-title,
                        proposal-body: proposal-body,
                        submission-fee: submission-fee,
                        deliberation-days: deliberation-days,
                        proposal-open: proposal-open
                    }
                )
            )

            (ok true)
        )
    )
)

;; Delegate proposal ownership
(define-public (delegate-proposal-ownership (proposal-id uint) (delegate principal))
    (begin
        (asserts! (proposal-id-valid proposal-id) (err ERR-PROPOSAL-ID-OOB))
        (asserts! (not (is-eq delegate 'SP000000000000000000002Q6VF78)) (err ERR-REVIEWER-NULL))

        (let
            ((proposal (unwrap! (map-get? proposal-queue { proposal-id: proposal-id }) (err ERR-PROPOSAL-MISSING))))

            (asserts! (is-eq tx-sender (get proposer proposal)) (err ERR-PROPOSER-ONLY))

            (map-set proposal-queue
                { proposal-id: proposal-id }
                (merge proposal { proposer: delegate })
            )

            (ok true)
        )
    )
)