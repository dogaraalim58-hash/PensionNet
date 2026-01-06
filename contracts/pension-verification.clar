;; title: PensionNet - Blockchain Pension Verification System
;; version: 1.0.0
;; summary: A comprehensive smart contract for preventing pension fraud through blockchain verification
;; description: This contract manages pensioner registration, verification, payout processing,
;;              and fraud prevention for a decentralized pension system.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PENSIONER-EXISTS (err u101))
(define-constant ERR-PENSIONER-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-PAYOUT-ALREADY-CLAIMED (err u105))
(define-constant ERR-VERIFICATION-REQUIRED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-COOLDOWN-PERIOD (err u108))
(define-constant ERR-INVALID-BENEFICIARY (err u109))
(define-constant ERR-PAYOUT-SUSPENDED (err u110))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MINIMUM-PAYOUT u1000000) ;; 1 STX minimum
(define-constant MAXIMUM-PAYOUT u100000000) ;; 100 STX maximum
(define-constant VERIFICATION-PERIOD u144) ;; ~24 hours in blocks
(define-constant PAYOUT-COOLDOWN u1008) ;; ~1 week in blocks

;; Status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-DECEASED u3)

;; Data variables
(define-data-var contract-balance uint u0)
(define-data-var total-pensioners uint u0)
(define-data-var total-payouts uint u0)
(define-data-var verification-fee uint u100000) ;; 0.1 STX
(define-data-var emergency-stop bool false)

;; Data maps for pensioner records
(define-map pensioners
  { pensioner-id: principal }
  {
    full-name: (string-ascii 100),
    date-of-birth: uint,
    registration-date: uint,
    verification-status: uint,
    monthly-benefit: uint,
    last-payout-block: uint,
    total-claimed: uint,
    beneficiary: (optional principal),
    is-active: bool,
    verification-hash: (buff 32)
  }
)

;; Map for payout records
(define-map payout-history
  { pensioner-id: principal, payout-id: uint }
  {
    amount: uint,
    payout-date: uint,
    verification-method: (string-ascii 50),
    status: (string-ascii 20)
  }
)

;; Map for verification requests
(define-map verification-requests
  { request-id: uint }
  {
    pensioner-id: principal,
    request-date: uint,
    verification-type: (string-ascii 30),
    status: (string-ascii 20),
    verifier: (optional principal)
  }
)

;; Map for authorized verifiers
(define-map authorized-verifiers
  { verifier: principal }
  {
    is-authorized: bool,
    verification-count: uint,
    authorization-date: uint
  }
)

;; Payout counter for unique IDs
(define-data-var payout-counter uint u0)
(define-data-var verification-counter uint u0)

;; Public function: Register new pensioner
(define-public (register-pensioner 
    (pensioner-id principal)
    (full-name (string-ascii 100))
    (date-of-birth uint)
    (monthly-benefit uint)
    (verification-hash (buff 32))
    (beneficiary (optional principal))
  )
  (begin
    ;; Check if emergency stop is active
    (asserts! (not (var-get emergency-stop)) ERR-NOT-AUTHORIZED)
    
    ;; Verify caller is authorized (contract owner for now)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Check pensioner doesn't already exist
    (asserts! (is-none (map-get? pensioners { pensioner-id: pensioner-id })) ERR-PENSIONER-EXISTS)
    
    ;; Validate monthly benefit amount
    (asserts! (and (>= monthly-benefit MINIMUM-PAYOUT) (<= monthly-benefit MAXIMUM-PAYOUT)) ERR-INVALID-AMOUNT)
    
    ;; Register the pensioner
    (map-set pensioners
      { pensioner-id: pensioner-id }
      {
        full-name: full-name,
        date-of-birth: date-of-birth,
        registration-date: burn-block-height,
        verification-status: STATUS-PENDING,
        monthly-benefit: monthly-benefit,
        last-payout-block: u0,
        total-claimed: u0,
        beneficiary: beneficiary,
        is-active: true,
        verification-hash: verification-hash
      }
    )
    
    ;; Update total pensioners count
    (var-set total-pensioners (+ (var-get total-pensioners) u1))
    
    (ok pensioner-id)
  )
)

;; Public function: Process pension payout
(define-public (process-payout (pensioner-id principal))
  (let (
    (pensioner-data (unwrap! (map-get? pensioners { pensioner-id: pensioner-id }) ERR-PENSIONER-NOT-FOUND))
    (current-payout-id (var-get payout-counter))
  )
    ;; Check if emergency stop is active
    (asserts! (not (var-get emergency-stop)) ERR-NOT-AUTHORIZED)
    
    ;; Verify pensioner is active and verified
    (asserts! (get is-active pensioner-data) ERR-INVALID-STATUS)
    (asserts! (is-eq (get verification-status pensioner-data) STATUS-VERIFIED) ERR-VERIFICATION-REQUIRED)
    
    ;; Check cooldown period has passed
    (asserts! (>= (- burn-block-height (get last-payout-block pensioner-data)) PAYOUT-COOLDOWN) ERR-COOLDOWN-PERIOD)
    
    ;; Check contract has sufficient balance
    (asserts! (>= (var-get contract-balance) (get monthly-benefit pensioner-data)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Process the payout
    (try! (stx-transfer? (get monthly-benefit pensioner-data) (as-contract tx-sender) pensioner-id))
    
    ;; Update pensioner record
    (map-set pensioners
      { pensioner-id: pensioner-id }
      (merge pensioner-data {
        last-payout-block: burn-block-height,
        total-claimed: (+ (get total-claimed pensioner-data) (get monthly-benefit pensioner-data))
      })
    )
    
    ;; Record payout history
    (map-set payout-history
      { pensioner-id: pensioner-id, payout-id: current-payout-id }
      {
        amount: (get monthly-benefit pensioner-data),
        payout-date: burn-block-height,
        verification-method: "blockchain-verification",
        status: "completed"
      }
    )
    
    ;; Update contract state
    (var-set contract-balance (- (var-get contract-balance) (get monthly-benefit pensioner-data)))
    (var-set total-payouts (+ (var-get total-payouts) u1))
    (var-set payout-counter (+ current-payout-id u1))
    
    (ok (get monthly-benefit pensioner-data))
  )
)

;; Public function: Submit verification request
(define-public (submit-verification-request 
    (pensioner-id principal)
    (verification-type (string-ascii 30))
  )
  (let (
    (current-request-id (var-get verification-counter))
    (pensioner-data (unwrap! (map-get? pensioners { pensioner-id: pensioner-id }) ERR-PENSIONER-NOT-FOUND))
  )
    ;; Only the pensioner themselves can request verification
    (asserts! (is-eq tx-sender pensioner-id) ERR-NOT-AUTHORIZED)
    
    ;; Check if pensioner is active
    (asserts! (get is-active pensioner-data) ERR-INVALID-STATUS)
    
    ;; Create verification request
    (map-set verification-requests
      { request-id: current-request-id }
      {
        pensioner-id: pensioner-id,
        request-date: burn-block-height,
        verification-type: verification-type,
        status: "pending",
        verifier: none
      }
    )
    
    (var-set verification-counter (+ current-request-id u1))
    (ok current-request-id)
  )
)

;; Public function: Verify pensioner status
(define-public (verify-pensioner-status 
    (request-id uint)
    (approved bool)
  )
  (let (
    (request-data (unwrap! (map-get? verification-requests { request-id: request-id }) ERR-PENSIONER-NOT-FOUND))
    (pensioner-id (get pensioner-id request-data))
    (pensioner-data (unwrap! (map-get? pensioners { pensioner-id: pensioner-id }) ERR-PENSIONER-NOT-FOUND))
    (verifier-data (map-get? authorized-verifiers { verifier: tx-sender }))
  )
    ;; Check if caller is an authorized verifier or contract owner
    (asserts! (or 
      (is-eq tx-sender CONTRACT-OWNER)
      (and (is-some verifier-data) (get is-authorized (unwrap-panic verifier-data)))
    ) ERR-NOT-AUTHORIZED)
    
    ;; Update verification request
    (map-set verification-requests
      { request-id: request-id }
      (merge request-data {
        status: (if approved "approved" "rejected"),
        verifier: (some tx-sender)
      })
    )
    
    ;; Update pensioner status if approved
    (if approved
      (map-set pensioners
        { pensioner-id: pensioner-id }
        (merge pensioner-data { verification-status: STATUS-VERIFIED })
      )
      (map-set pensioners
        { pensioner-id: pensioner-id }
        (merge pensioner-data { verification-status: STATUS-SUSPENDED })
      )
    )
    
    ;; Update verifier statistics
    (match verifier-data
      verifier-record (
        map-set authorized-verifiers
          { verifier: tx-sender }
          (merge verifier-record { verification-count: (+ (get verification-count verifier-record) u1) })
      )
      true ;; Contract owner verification doesn't update verifier stats
    )
    
    (ok approved)
  )
)

;; Public function: Add funds to contract
(define-public (fund-contract (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok amount)
  )
)

;; Public function: Update pensioner beneficiary
(define-public (update-beneficiary (new-beneficiary principal))
  (let (
    (pensioner-data (unwrap! (map-get? pensioners { pensioner-id: tx-sender }) ERR-PENSIONER-NOT-FOUND))
  )
    (asserts! (get is-active pensioner-data) ERR-INVALID-STATUS)
    
    (map-set pensioners
      { pensioner-id: tx-sender }
      (merge pensioner-data { beneficiary: (some new-beneficiary) })
    )
    
    (ok new-beneficiary)
  )
)

;; Admin function: Authorize verifier
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set authorized-verifiers
      { verifier: verifier }
      {
        is-authorized: true,
        verification-count: u0,
        authorization-date: burn-block-height
      }
    )
    
    (ok verifier)
  )
)

;; Admin function: Emergency stop
(define-public (toggle-emergency-stop)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set emergency-stop (not (var-get emergency-stop)))
    (ok (var-get emergency-stop))
  )
)

;; Read-only function: Get pensioner details
(define-read-only (get-pensioner-details (pensioner-id principal))
  (map-get? pensioners { pensioner-id: pensioner-id })
)

;; Read-only function: Get payout history
(define-read-only (get-payout-history (pensioner-id principal) (payout-id uint))
  (map-get? payout-history { pensioner-id: pensioner-id, payout-id: payout-id })
)

;; Read-only function: Get verification request
(define-read-only (get-verification-request (request-id uint))
  (map-get? verification-requests { request-id: request-id })
)

;; Read-only function: Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers { verifier: verifier })
    verifier-data (get is-authorized verifier-data)
    false
  )
)

;; Read-only function: Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-pensioners: (var-get total-pensioners),
    total-payouts: (var-get total-payouts),
    contract-balance: (var-get contract-balance),
    verification-fee: (var-get verification-fee),
    emergency-stop: (var-get emergency-stop)
  }
)

;; Read-only function: Check eligibility for payout
(define-read-only (check-payout-eligibility (pensioner-id principal))
  (match (map-get? pensioners { pensioner-id: pensioner-id })
    pensioner-data (
      ok {
        eligible: (and 
          (get is-active pensioner-data)
          (is-eq (get verification-status pensioner-data) STATUS-VERIFIED)
          (>= (- burn-block-height (get last-payout-block pensioner-data)) PAYOUT-COOLDOWN)
        ),
        next-payout-block: (+ (get last-payout-block pensioner-data) PAYOUT-COOLDOWN),
        blocks-remaining: (if (>= (- burn-block-height (get last-payout-block pensioner-data)) PAYOUT-COOLDOWN)
          u0
          (- PAYOUT-COOLDOWN (- burn-block-height (get last-payout-block pensioner-data)))
        )
      }
    )
    ERR-PENSIONER-NOT-FOUND
  )
)

;; Private function: Validate pensioner status
(define-private (validate-pensioner-status (pensioner-id principal))
  (match (map-get? pensioners { pensioner-id: pensioner-id })
    pensioner-data (
      and
        (get is-active pensioner-data)
        (is-eq (get verification-status pensioner-data) STATUS-VERIFIED)
    )
    false
  )
)

