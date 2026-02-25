;; ================================================================
;; Enhanced KYC Verification Registry
;; On-chain identity verification + bond-backed compliance model
;; ================================================================

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant COMPLIANCE-OFFICER tx-sender)

(define-constant ERR-OFFICER-ONLY (err u400))
(define-constant ERR-ALREADY-VERIFIED (err u401))
(define-constant ERR-IDENTITY-NOT_FOUND (err u402))
(define-constant ERR-INVALID-LEVEL (err u403))
(define-constant ERR-SYSTEM-FROZEN (err u404))
(define-constant ERR-VERIFICATION-PENDING (err u405))
(define-constant ERR-BOND-INSUFFICIENT (err u406))
(define-constant ERR-TRANSFER-FAILED (err u407))
(define-constant ERR-LEVEL-CALC-FAULT (err u408))
(define-constant ERR-BOND-SHORTFALL (err u409))
(define-constant ERR-RECLAIM-FAILED (err u410))
(define-constant ERR-NO-PENDING-REQUEST (err u411))
(define-constant ERR-LEVEL-EXCEEDS-MAX (err u412))

(define-constant MAX-VERIFICATION-LEVEL u5)
(define-constant MINIMUM-BOND u1000000) ;; 1 STX minimum (in microstacks)

;; 0.06% fee (6 basis points)
(define-constant BOND-RATE u6)
(define-constant PRECISION-BASE u10000)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Data Variables
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-data-var verified-count uint u0)
(define-data-var bond-treasury uint u0)
(define-data-var system-frozen bool false)
(define-data-var audit-entry-id uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Maps
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-map identity-bonds principal uint)
(define-map verification-level principal uint)
(define-map verification-pending principal bool)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; ===================== READ-ONLY FUNCTIONS =======================
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-identity-bond (subject principal))
  (default-to u0 (map-get? identity-bonds subject))
)

(define-read-only (get-verification-level (subject principal))
  (default-to u0 (map-get? verification-level subject))
)

(define-read-only (is-pending (subject principal))
  (default-to false (map-get? verification-pending subject))
)

(define-read-only (get-verified-count)
  (var-get verified-count)
)

(define-read-only (get-bond-treasury)
  (var-get bond-treasury)
)

(define-read-only (calculate-bond-fee (amount uint))
  (/ (* amount BOND-RATE) PRECISION-BASE)
)

(define-read-only (get-treasury-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-system-frozen)
  (var-get system-frozen)
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; ===================== PRIVATE FUNCTIONS =========================
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (increment-audit)
  (var-set audit-entry-id (+ (var-get audit-entry-id) u1))
)

(define-private (issue-level (subject principal) (bond uint))
  (let ((current (get-verification-level subject)))
    (if (>= current MAX-VERIFICATION-LEVEL)
        ERR-LEVEL-EXCEEDS-MAX
        (begin
          (map-set verification-level subject (+ current u1))
          (ok true))))
)

(define-private (slash-bond (subject principal) (amount uint))
  (let ((current (get-identity-bond subject)))
    (if (< current amount)
        ERR-BOND-SHORTFALL
        (begin
          (map-set identity-bonds subject (- current amount))
          (var-set bond-treasury (- (var-get bond-treasury) amount))
          (ok true))))
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; ===================== PUBLIC FUNCTIONS ==========================
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Submit for verification (enters pending state)
(define-public (submit-for-verification (bond-amount uint))
  (if (var-get system-frozen)
      ERR-SYSTEM-FROZEN
      (if (< bond-amount MINIMUM-BOND)
          ERR-BOND-INSUFFICIENT
          (if (is-pending tx-sender)
              ERR-VERIFICATION-PENDING
              (begin
                (try! (stx-transfer? bond-amount tx-sender (as-contract tx-sender)))
                (map-set identity-bonds tx-sender bond-amount)
                (map-set verification-pending tx-sender true)
                (var-set bond-treasury (+ (var-get bond-treasury) bond-amount))
                (increment-audit)
                (ok true))))))

;; Officer approves verification
(define-public (approve-verification (subject principal))
  (if (is-eq tx-sender COMPLIANCE-OFFICER)
      (if (not (is-pending subject))
          ERR-NO-PENDING-REQUEST
          (begin
            (try! (issue-level subject (get-identity-bond subject)))
            (map-set verification-pending subject false)
            (var-set verified-count (+ (var-get verified-count) u1))
            (increment-audit)
            (ok true)))
      ERR-OFFICER-ONLY)
)

;; Officer rejects verification (optional slashing)
(define-public (reject-verification (subject principal) (slash-amount uint))
  (if (is-eq tx-sender COMPLIANCE-OFFICER)
      (if (not (is-pending subject))
          ERR-NO-PENDING-REQUEST
          (begin
            (try! (slash-bond subject slash-amount))
            (map-set verification-pending subject false)
            (increment-audit)
            (ok true)))
      ERR-OFFICER-ONLY)
)

;; Redeem bond (after approval)
(define-public (redeem-bond (amount uint))
  (let ((current-bond (get-identity-bond tx-sender)))
    (if (> amount current-bond)
        ERR-BOND-SHORTFALL
        (begin
          (map-set identity-bonds tx-sender (- current-bond amount))
          (var-set bond-treasury (- (var-get bond-treasury) amount))
          (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
          (increment-audit)
          (ok amount))))
)

;; Resubmit with fee
(define-public (resubmit-verification (bond-amount uint))
  (let ((fee (calculate-bond-fee bond-amount))
        (total (+ bond-amount (calculate-bond-fee bond-amount))))
    (try! (stx-transfer? total tx-sender (as-contract tx-sender)))
    (map-set verification-pending tx-sender true)
    (var-set bond-treasury (+ (var-get bond-treasury) bond-amount))
    (increment-audit)
    (ok total))
)

;; Freeze / Unfreeze system
(define-public (set-system-frozen (frozen bool))
  (if (is-eq tx-sender COMPLIANCE-OFFICER)
      (begin
        (var-set system-frozen frozen)
        (increment-audit)
        (ok true))
      ERR-OFFICER-ONLY)
)

;; Seize treasury funds
(define-public (seize-bonds (amount uint))
  (if (is-eq tx-sender COMPLIANCE-OFFICER)
      (if (> amount (var-get bond-treasury))
          ERR-BOND-SHORTFALL
          (begin
            (try! (as-contract (stx-transfer? amount tx-sender COMPLIANCE-OFFICER)))
            (var-set bond-treasury (- (var-get bond-treasury) amount))
            (increment-audit)
            (ok true)))
      ERR-OFFICER-ONLY)
)

;; Emergency reclaim
(define-public (emergency-reclaim (amount uint))
  (if (is-eq tx-sender COMPLIANCE-OFFICER)
      (as-contract (stx-transfer? amount tx-sender COMPLIANCE-OFFICER))
      ERR-OFFICER-ONLY)
)