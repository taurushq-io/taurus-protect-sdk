# Taurus-PROTECT Go SDK

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

A Go SDK for interacting with the Taurus-PROTECT API, providing secure cryptocurrency custody and transaction management capabilities.

## Documentation

| Document | Description |
|----------|-------------|
| [Key Concepts](docs/CONCEPTS.md) | Go model types, exceptions, and domain concepts |
| [SDK Overview](docs/SDK_OVERVIEW.md) | Architecture, packages, and design patterns |
| [Authentication](docs/AUTHENTICATION.md) | TPV1 authentication and cryptographic operations |
| [Services Reference](docs/SERVICES.md) | Complete API documentation for all 44 services |
| [Usage Examples](docs/USAGE_EXAMPLES.md) | Go code examples and common patterns |
| [Whitelisted Address Verification](docs/WHITELISTED_ADDRESS_VERIFICATION.md) | 6-step verification flow |

## Quick Start

### Prerequisites

- Go 1.26.11 or higher (a supported Go release with current security fixes)
- Go modules enabled

### Installation

Install the SDK using Go modules:

```bash
go get github.com/taurushq-io/taurus-protect-sdk/taurus-protect-sdk-go
```

Or add to your `go.mod`:

```go
require github.com/taurushq-io/taurus-protect-sdk/taurus-protect-sdk-go v1.0.0
```

### Dependencies

The SDK requires the following packages (installed automatically):

| Package | Purpose |
|---------|---------|
| `google.golang.org/protobuf` | Protocol buffer support |
| Standard library | HTTP client, crypto, encoding |

### Client Initialization

```go
import "github.com/taurushq-io/taurus-protect-sdk/taurus-protect-sdk-go/pkg/protect"

// SuperAdmin public keys are required — client-side rules verification is mandatory.
superAdminKeys := []string{
    "-----BEGIN PUBLIC KEY-----\nMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE...\n-----END PUBLIC KEY-----",
}

client, err := protect.NewClient(
    "https://api.protect.taurushq.com",
    protect.WithCredentials(protect.APIKeyCredentials(apiKey, apiSecret)),
    protect.WithSuperAdminKeysPEM(superAdminKeys),
    protect.WithMinValidSignatures(1),
)
if err != nil {
    log.Fatal(err)
}
defer client.Close()

// Use the client
wallets, _, err := client.Wallets().ListWallets(ctx, nil)
```

Build the credentials with `protect.APIKeyCredentials(apiKey, apiSecret)` for TPV1-HMAC,
or `protect.BearerTokenProviderCredentials(fn)` for a per-request Bearer token. Raise
`WithMinValidSignatures` for multi-signature governance verification.

See [Authentication](docs/AUTHENTICATION.md) for more initialization options.

## Services

The SDK provides 44 services organized into core services and the TaurusNetwork namespace.

### Core Services (39 services)

| Service | Access | Purpose |
|---------|--------|---------|
| `WalletService` | `client.Wallets()` | Wallet creation, retrieval, balance history |
| `AddressService` | `client.Addresses()` | Address management, proof of reserve |
| `RequestService` | `client.Requests()` | Transaction requests and approvals |
| `TransactionService` | `client.Transactions()` | Transaction queries and export |
| `BalanceService` | `client.Balances()` | Balance queries across assets |
| `CurrencyService` | `client.Currencies()` | Currency and blockchain information |
| `GovernanceRuleService` | `client.GovernanceRules()` | Governance rules with signature verification |
| `WhitelistedAddressService` | `client.WhitelistedAddresses()` | Address whitelisting with verification |
| `WhitelistedAssetService` | `client.WhitelistedAssets()` | Asset/contract whitelisting |
| `AuditService` | `client.Audits()` | Audit log queries |
| `ChangeService` | `client.Changes()` | Configuration change tracking |
| `FeeService` | `client.Fees()` | Transaction fee information |
| `PriceService` | `client.Prices()` | Verified prices, history and conversion |
| `AirGapService` | `client.AirGap()` | Air-gap signing operations |
| `StakingService` | `client.Staking()` | Multi-chain staking information |
| `WhitelistedContractService` | `client.WhitelistedContracts()` | Smart contract whitelisting |
| `BusinessRuleService` | `client.BusinessRules()` | Business rule management |
| `ReservationService` | `client.Reservations()` | Balance reservations |
| `MultiFactorSignatureService` | `client.MultiFactorSignature()` | Multi-factor signature operations |
| `UserService` | `client.Users()` | User management |
| `GroupService` | `client.Groups()` | User group management |
| `VisibilityGroupService` | `client.VisibilityGroups()` | Visibility group management |
| `ConfigService` | `client.Config()` | System configuration |
| `WebhookService` | `client.Webhooks()` | Webhook management |
| `WebhookCallService` | `client.WebhookCalls()` | Webhook call history |
| `TagService` | `client.Tags()` | Tag management |
| `AssetService` | `client.Assets()` | Asset balances and the v2 asset registry |
| `ActionService` | `client.Actions()` | Action management |
| `BlockchainService` | `client.Blockchains()` | Blockchain information |
| `ExchangeService` | `client.Exchanges()` | Exchange integration |
| `FiatService` | `client.Fiat()` | Fiat providers, accounts and entities |
| `EarnService` | `client.Earn()` | Earn rewards |
| `FeePayerService` | `client.FeePayers()` | Fee payer management |
| `HealthService` | `client.Health()` | API health checks |
| `JobService` | `client.Jobs()` | Background job management |
| `ScoreService` | `client.Scores()` | Risk scoring operations |
| `StatisticsService` | `client.Statistics()` | Platform statistics |
| `TokenMetadataService` | `client.TokenMetadata()` | Token metadata information |
| `UserDeviceService` | `client.UserDevices()` | User device management |

### TaurusNetwork Services (5 services)

| Service | Access | Purpose |
|---------|--------|---------|
| `ParticipantService` | `client.TaurusNetwork().Participants()` | Participant management |
| `PledgeService` | `client.TaurusNetwork().Pledges()` | Pledge lifecycle operations |
| `LendingService` | `client.TaurusNetwork().Lending()` | Lending offers and agreements |
| `SettlementService` | `client.TaurusNetwork().Settlements()` | Settlement operations |
| `SharingService` | `client.TaurusNetwork().Sharing()` | Address and asset sharing |

See [Services Reference](docs/SERVICES.md) for complete API documentation.

## Basic Usage

### List Wallets

```go
ctx := context.Background()

// Walk every wallet, 50 at a time. Pagination is never nil on success.
opts := &model.ListWalletsOptions{Limit: 50}
for {
    wallets, pagination, err := client.Wallets().ListWallets(ctx, opts)
    if err != nil {
        return err
    }
    for _, wallet := range wallets {
        fmt.Printf("%s: %s (%s/%s)\n", wallet.Name, wallet.Currency, wallet.Blockchain, wallet.Network)
    }
    if !pagination.HasMore {
        fmt.Printf("Total wallets: %d\n", pagination.TotalItems)
        break
    }
    opts.Offset = pagination.NextOffset
}
```

Every list method pages this way. Offset lists (wallets, addresses, transactions, users,
groups, fee payers, actions, whitelists) return a `*model.Pagination` — continue with its
`NextOffset`; every other list returns a `model.CursorPage` in its result's `Page` field —
continue with its `NextCursor`; stop when `HasMore` is false. A page size of 0 selects
`model.DefaultPageSize` (20); above `model.MaxPageSize` (100) is an error. See
[docs/CONCEPTS.md](docs/CONCEPTS.md#pagination).

### Create a Wallet

```go
wallet, err := client.Wallets().CreateWallet(ctx, &model.CreateWalletRequest{
    Name:     "Trading Wallet",
    Currency: "ETH",
})
if err != nil {
    return err
}
fmt.Printf("Created wallet ID: %s\n", wallet.ID)
```

### Approve Transaction Requests

```go
import (
    "crypto/ecdsa"
    "github.com/taurushq-io/taurus-protect-sdk/taurus-protect-sdk-go/pkg/protect/crypto"
)

// Load your private key (takes a PEM string, not bytes)
privateKey, err := crypto.DecodePrivateKeyPEM(pemString)
if err != nil {
    return err
}

// Get requests pending approval
result, err := client.Requests().ListRequestsForApproval(ctx, &model.ListRequestsOptions{
    PageSize: 10,
})
if err != nil {
    return err
}

if len(result.Requests) > 0 {
    // Approve with ECDSA signature
    signedCount, err := client.Requests().ApproveRequests(ctx, result.Requests, privateKey)
    if err != nil {
        return err
    }
    fmt.Printf("Approved %d request(s)\n", signedCount)
}
```

### TaurusNetwork Operations

```go
// Get my participant info
me, err := client.TaurusNetwork().Participants().GetMyParticipant(ctx)
if err != nil {
    return err
}
fmt.Printf("Participant: %s\n", me.Participant.Name)

// List pledges
pledges, page, err := client.TaurusNetwork().Pledges().ListPledges(ctx, &taurusnetwork.ListPledgesOptions{
    PageSize: 10,
})
if err != nil {
    return err
}
for _, pledge := range pledges {
    fmt.Printf("Pledge %s: %s\n", pledge.ID, pledge.Status)
}
if page.HasMore {
    // Pass page.NextCursor as ListPledgesOptions.Cursor for the next page.
}

// List shared addresses
shared, err := client.TaurusNetwork().Sharing().ListSharedAddresses(ctx, nil)
if err != nil {
    return err
}
fmt.Printf("Shared addresses: %d\n", len(shared.SharedAddresses))
```

### Error Handling

```go
import (
    "errors"
    "github.com/taurushq-io/taurus-protect-sdk/taurus-protect-sdk-go/pkg/protect"
)

wallet, err := client.Wallets().GetWallet(ctx, "999999")
if err != nil {
    if errors.Is(err, protect.ErrNotFound) {
        fmt.Println("Wallet not found")
    } else if errors.Is(err, protect.ErrRateLimit) {
        if apiErr, ok := protect.IsAPIError(err); ok && apiErr.RetryAfter > 0 {
            fmt.Printf("Rate limited, retry after %v\n", apiErr.RetryAfter)
            time.Sleep(apiErr.RetryAfter)
        }
    } else if protect.IsIntegrityError(err) {
        // Security error - DO NOT retry
        fmt.Printf("Integrity verification failed: %v\n", err)
    } else if apiErr, ok := protect.IsAPIError(err); ok {
        if apiErr.IsRetryable() {
            fmt.Printf("Retryable error: %s\n", apiErr.Message)
        } else {
            fmt.Printf("Non-retryable error: %s\n", apiErr.Message)
        }
    }
    return err
}
```

See [Usage Examples](docs/USAGE_EXAMPLES.md) for comprehensive examples.

## Build Commands

```bash
# Build and test (default) - USE THIS TO VERIFY CHANGES
./build.sh

# Build only
./build.sh build

# Run unit tests only
./build.sh unit

# Run golangci-lint (pinned release, fetched on first use; no install needed)
./build.sh lint

# Report reachable known vulnerabilities (govulncheck, stdlib included)
./build.sh vuln

# Code generation (OpenAPI + protobuf)
./build.sh generate

# Clean build artifacts
./build.sh clean
```

## Development

### Running Tests

```bash
# Run all unit tests (includes verbose output and coverage)
./build.sh unit

# Run a single test by name pattern
./build.sh unit-one TestMapWallet

# Run all integration tests (requires API access, see below)
./build.sh integration

# Run a single integration test by name pattern
./build.sh integration-one TestListWallets
```

### Integration Tests

Integration tests require environment configuration:

```bash
export PROTECT_INTEGRATION_TEST=true
export PROTECT_API_HOST="https://your-api-host.com"
export PROTECT_API_KEY="your-api-key"
export PROTECT_API_SECRET="your-hex-encoded-secret"

./build.sh integration
```

## License

This code is copyright (c) 2025 Taurus SA. It is released under the [MIT license](./LICENSE).
