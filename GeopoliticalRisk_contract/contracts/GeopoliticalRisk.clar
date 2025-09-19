
;; title: GeopoliticalRisk
;; version: 1.0.0
;; summary: A synthetic assets smart contract tracking political instability and sovereign risk across nations
;; description: This contract manages geopolitical risk assessments, allowing oracles to update risk scores
;;              and users to create synthetic assets based on these risk metrics

;; traits
;;

;; token definitions
(define-fungible-token geopolitical-risk-token)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_COUNTRY (err u101))
(define-constant ERR_INVALID_RISK_SCORE (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_ORACLE_NOT_AUTHORIZED (err u104))
(define-constant ERR_COUNTRY_NOT_FOUND (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))

;; Maximum risk score (0-1000 scale, where 1000 = highest risk)
(define-constant MAX_RISK_SCORE u1000)

;; data vars
(define-data-var oracle-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var total-countries uint u0)

;; data maps
;; Country risk data
(define-map country-risk-data
  { country-code: (string-ascii 3) }
  {
    risk-score: uint,
    last-updated: uint,
    oracle: principal,
    name: (string-ascii 50)
  }
)

;; Authorized oracles
(define-map authorized-oracles
  { oracle: principal }
  { authorized: bool }
)

;; Synthetic asset positions
(define-map synthetic-positions
  { user: principal, country-code: (string-ascii 3) }
  {
    amount: uint,
    entry-risk-score: uint,
    created-at: uint
  }
)

;; User balances for collateral
(define-map user-collateral
  { user: principal }
  { balance: uint }
)

;; public functions

;; Initialize contract - only owner can call
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-oracles { oracle: CONTRACT_OWNER } { authorized: true })
    (ok true)
  )
)

;; Add authorized oracle - only owner
(define-public (add-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-oracles { oracle: oracle } { authorized: true })
    (ok true)
  )
)

;; Remove oracle authorization - only owner
(define-public (remove-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-oracles { oracle: oracle } { authorized: false })
    (ok true)
  )
)

;; Update country risk score - only authorized oracles
(define-public (update-country-risk
  (country-code (string-ascii 3))
  (risk-score uint)
  (country-name (string-ascii 50)))
  (let
    (
      (oracle-authorized (default-to false (get authorized (map-get? authorized-oracles { oracle: tx-sender }))))
    )
    (asserts! oracle-authorized ERR_ORACLE_NOT_AUTHORIZED)
    (asserts! (<= risk-score MAX_RISK_SCORE) ERR_INVALID_RISK_SCORE)

    ;; Check if country exists, if not increment total
    (if (is-none (map-get? country-risk-data { country-code: country-code }))
      (var-set total-countries (+ (var-get total-countries) u1))
      true
    )

    (map-set country-risk-data
      { country-code: country-code }
      {
        risk-score: risk-score,
        last-updated: block-height,
        oracle: tx-sender,
        name: country-name
      }
    )
    (ok true)
  )
)

;; Deposit collateral for synthetic positions
(define-public (deposit-collateral (amount uint))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? user-collateral { user: tx-sender }))))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)

    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update user collateral balance
    (map-set user-collateral
      { user: tx-sender }
      { balance: (+ current-balance amount) }
    )
    (ok true)
  )
)

;; Withdraw collateral
(define-public (withdraw-collateral (amount uint))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? user-collateral { user: tx-sender }))))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)

    ;; Transfer STX from contract to user
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

    ;; Update user collateral balance
    (map-set user-collateral
      { user: tx-sender }
      { balance: (- current-balance amount) }
    )
    (ok true)
  )
)

;; Create synthetic position based on country risk
(define-public (create-synthetic-position
  (country-code (string-ascii 3))
  (amount uint))
  (let
    (
      (country-data (map-get? country-risk-data { country-code: country-code }))
      (user-balance (default-to u0 (get balance (map-get? user-collateral { user: tx-sender }))))
      (existing-position (map-get? synthetic-positions { user: tx-sender, country-code: country-code }))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-some country-data) ERR_COUNTRY_NOT_FOUND)
    (asserts! (>= user-balance amount) ERR_INSUFFICIENT_BALANCE)

    (let
      (
        (risk-score (get risk-score (unwrap-panic country-data)))
        (existing-amount (match existing-position
          some-position (get amount some-position)
          u0
        ))
      )

      ;; Update or create position
      (map-set synthetic-positions
        { user: tx-sender, country-code: country-code }
        {
          amount: (+ existing-amount amount),
          entry-risk-score: risk-score,
          created-at: block-height
        }
      )

      ;; Deduct collateral
      (map-set user-collateral
        { user: tx-sender }
        { balance: (- user-balance amount) }
      )

      ;; Mint synthetic tokens
      (try! (ft-mint? geopolitical-risk-token amount tx-sender))
      (ok true)
    )
  )
)

;; Close synthetic position
(define-public (close-synthetic-position
  (country-code (string-ascii 3))
  (amount uint))
  (let
    (
      (position (map-get? synthetic-positions { user: tx-sender, country-code: country-code }))
      (country-data (map-get? country-risk-data { country-code: country-code }))
      (user-balance (default-to u0 (get balance (map-get? user-collateral { user: tx-sender }))))
    )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-some position) ERR_COUNTRY_NOT_FOUND)
    (asserts! (is-some country-data) ERR_COUNTRY_NOT_FOUND)

    (let
      (
        (position-data (unwrap-panic position))
        (position-amount (get amount position-data))
        (entry-risk (get entry-risk-score position-data))
        (current-risk (get risk-score (unwrap-panic country-data)))
        (payout (calculate-payout amount entry-risk current-risk))
      )
      (asserts! (>= position-amount amount) ERR_INSUFFICIENT_BALANCE)

      ;; Burn synthetic tokens
      (try! (ft-burn? geopolitical-risk-token amount tx-sender))

      ;; Update position
      (if (is-eq position-amount amount)
        ;; Close entire position
        (map-delete synthetic-positions { user: tx-sender, country-code: country-code })
        ;; Partial close
        (map-set synthetic-positions
          { user: tx-sender, country-code: country-code }
          {
            amount: (- position-amount amount),
            entry-risk-score: entry-risk,
            created-at: (get created-at position-data)
          }
        )
      )

      ;; Return collateral plus/minus payout
      (map-set user-collateral
        { user: tx-sender }
        { balance: (+ user-balance payout) }
      )
      (ok payout)
    )
  )
)

;; read only functions

;; Get country risk data
(define-read-only (get-country-risk (country-code (string-ascii 3)))
  (map-get? country-risk-data { country-code: country-code })
)

;; Get user collateral balance
(define-read-only (get-user-collateral (user principal))
  (default-to u0 (get balance (map-get? user-collateral { user: user })))
)

;; Get synthetic position
(define-read-only (get-synthetic-position (user principal) (country-code (string-ascii 3)))
  (map-get? synthetic-positions { user: user, country-code: country-code })
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (get authorized (map-get? authorized-oracles { oracle: oracle })))
)

;; Get total number of countries tracked
(define-read-only (get-total-countries)
  (var-get total-countries)
)

;; Get oracle fee
(define-read-only (get-oracle-fee)
  (var-get oracle-fee)
)

;; Calculate potential payout for a position
(define-read-only (calculate-position-value
  (user principal)
  (country-code (string-ascii 3)))
  (let
    (
      (position (map-get? synthetic-positions { user: user, country-code: country-code }))
      (country-data (map-get? country-risk-data { country-code: country-code }))
    )
    (if (and (is-some position) (is-some country-data))
      (let
        (
          (position-data (unwrap-panic position))
          (amount (get amount position-data))
          (entry-risk (get entry-risk-score position-data))
          (current-risk (get risk-score (unwrap-panic country-data)))
        )
        (some (calculate-payout amount entry-risk current-risk))
      )
      none
    )
  )
)

;; private functions

;; Calculate payout based on risk change
(define-private (calculate-payout (amount uint) (entry-risk uint) (current-risk uint))
  (if (> current-risk entry-risk)
    ;; Risk increased - position gains value
    (+ amount (/ (* amount (- current-risk entry-risk)) MAX_RISK_SCORE))
    ;; Risk decreased - position loses value
    (if (> entry-risk current-risk)
      (- amount (/ (* amount (- entry-risk current-risk)) MAX_RISK_SCORE))
      amount
    )
  )
)
