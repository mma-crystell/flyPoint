;; title: flyPoint - Loyalty Rewards Token
;; version: 1.0.0
;; summary: Tokenizes loyalty rewards (airline miles) as a fungible currency derivative
;; description: Enables permissionless transfer and integration with synthetic redemption markets

;; traits
;; Implements SIP-010 fungible token standard
;; trait reference: 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard.sip-010-trait

;; token definitions
(define-fungible-token fly-point)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-partner-not-found (err u104))
(define-constant err-partner-suspended (err u105))
(define-constant err-redemption-not-found (err u106))
(define-constant err-redemption-expired (err u107))

;; Token metadata constants
(define-constant token-name "FlyPoint")
(define-constant token-symbol "FLY")
(define-constant token-decimals u6)
(define-constant token-uri u"https://flypoint.io/token-metadata.json")

;; data vars
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)
(define-data-var mint-fee uint u100000) ;; Fee in microSTX for minting
(define-data-var transfer-enabled bool true)

;; data maps
;; Track authorized minting partners (airlines, hotel chains, etc.)
(define-map authorized-partners
    principal
    {
        name: (string-ascii 50),
        active: bool,
        total-minted: uint,
        conversion-rate: uint ;; Rate per 1 STX
    }
)

;; Track redemption markets for synthetic rewards
(define-map redemption-markets
    uint ;; market-id
    {
        provider: principal,
        description: (string-utf8 256),
        rate: uint, ;; Points required per unit
        active: bool,
        total-redeemed: uint
    }
)

(define-data-var next-market-id uint u1)

;; Track user balances and metadata
(define-map user-metadata
    principal
    {
        total-earned: uint,
        total-spent: uint,
        partner-source: principal
    }
)

;; public functions

;; SIP-010 Standard Functions

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (asserts! (var-get transfer-enabled) err-not-authorized)
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)

        (try! (ft-transfer? fly-point amount sender recipient))

        ;; Update recipient metadata
        (map-set user-metadata recipient
            (merge (default-user-metadata recipient)
                { total-earned: (+ (get total-earned (default-user-metadata recipient)) amount) }
            )
        )

        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

(define-read-only (get-name)
    (ok token-name)
)

(define-read-only (get-symbol)
    (ok token-symbol)
)

(define-read-only (get-decimals)
    (ok token-decimals)
)

(define-read-only (get-balance (account principal))
    (ok (ft-get-balance fly-point account))
)

(define-read-only (get-total-supply)
    (ok (ft-get-supply fly-point))
)

(define-read-only (get-token-uri)
    (ok (some token-uri))
)

;; Custom Functions

;; Mint new fly points (only authorized partners)
(define-public (mint (amount uint) (recipient principal))
    (let
        (
            (partner-info (unwrap! (map-get? authorized-partners tx-sender) err-not-authorized))
        )
        (asserts! (get active partner-info) err-partner-suspended)
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Mint tokens
        (try! (ft-mint? fly-point amount recipient))

        ;; Update partner stats
        (map-set authorized-partners tx-sender
            (merge partner-info
                { total-minted: (+ (get total-minted partner-info) amount) }
            )
        )

        ;; Update user metadata
        (map-set user-metadata recipient
            (merge (default-user-metadata recipient)
                {
                    total-earned: (+ (get total-earned (default-user-metadata recipient)) amount),
                    partner-source: tx-sender
                }
            )
        )

        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

;; Burn fly points for redemption
(define-public (burn (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get contract-paused)) err-not-authorized)

        (try! (ft-burn? fly-point amount tx-sender))

        ;; Update user metadata
        (map-set user-metadata tx-sender
            (merge (default-user-metadata tx-sender)
                { total-spent: (+ (get total-spent (default-user-metadata tx-sender)) amount) }
            )
        )

        (var-set total-supply (- (var-get total-supply) amount))
        (ok true)
    )
)

;; Redeem points in a specific market
(define-public (redeem-in-market (market-id uint) (amount uint))
    (let
        (
            (market (unwrap! (map-get? redemption-markets market-id) err-redemption-not-found))
        )
        (asserts! (get active market) err-redemption-expired)
        (asserts! (>= amount (get rate market)) err-invalid-amount)
        (asserts! (not (var-get contract-paused)) err-not-authorized)

        ;; Burn the points
        (try! (burn amount))

        ;; Update market stats
        (map-set redemption-markets market-id
            (merge market
                { total-redeemed: (+ (get total-redeemed market) amount) }
            )
        )

        (ok true)
    )
)

;; Admin: Add authorized partner
(define-public (add-partner (partner principal) (name (string-ascii 50)) (conversion-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (ok (map-set authorized-partners partner
            {
                name: name,
                active: true,
                total-minted: u0,
                conversion-rate: conversion-rate
            }
        ))
    )
)

;; Admin: Update partner status
(define-public (update-partner-status (partner principal) (active bool))
    (let
        (
            (partner-info (unwrap! (map-get? authorized-partners partner) err-partner-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (ok (map-set authorized-partners partner
            (merge partner-info { active: active })
        ))
    )
)

;; Admin: Create redemption market
(define-public (create-redemption-market (provider principal) (description (string-utf8 256)) (rate uint))
    (let
        (
            (market-id (var-get next-market-id))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> rate u0) err-invalid-amount)

        (map-set redemption-markets market-id
            {
                provider: provider,
                description: description,
                rate: rate,
                active: true,
                total-redeemed: u0
            }
        )

        (var-set next-market-id (+ market-id u1))
        (ok market-id)
    )
)

;; Admin: Update redemption market status
(define-public (update-market-status (market-id uint) (active bool))
    (let
        (
            (market (unwrap! (map-get? redemption-markets market-id) err-redemption-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (ok (map-set redemption-markets market-id
            (merge market { active: active })
        ))
    )
)

;; Admin: Update market rate
(define-public (update-market-rate (market-id uint) (new-rate uint))
    (let
        (
            (market (unwrap! (map-get? redemption-markets market-id) err-redemption-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)

        (ok (map-set redemption-markets market-id
            (merge market { rate: new-rate })
        ))
    )
)

;; Admin: Toggle contract pause state
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set contract-paused paused))
    )
)

;; Admin: Toggle transfer enabled
(define-public (set-transfer-enabled (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set transfer-enabled enabled))
    )
)

;; read only functions

(define-read-only (get-partner-info (partner principal))
    (map-get? authorized-partners partner)
)

(define-read-only (get-market-info (market-id uint))
    (map-get? redemption-markets market-id)
)

(define-read-only (get-user-metadata (user principal))
    (some (default-user-metadata user))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (is-transfer-enabled)
    (ok (var-get transfer-enabled))
)

(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions

(define-private (default-user-metadata (user principal))
    (default-to
        {
            total-earned: u0,
            total-spent: u0,
            partner-source: contract-owner
        }
        (map-get? user-metadata user)
    )
)
