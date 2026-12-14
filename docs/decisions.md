# Prospereum — Protocol Decisions Log

**Record every significant decision here: what was decided, why, and by whom.**

---

## Locked Design Decisions (from Dev Spec v2.10)

These are FROZEN. Do not deviate without Jason's explicit approval.

| Decision | Value | Rationale |
|----------|-------|-----------|
| Emission model | Epoch-based (weekly), not per-claim | Predictable, gas-efficient |
| Mining primitive | Vault-executed PSRE buys only | Proof of real demand |
| Vault sells | Disabled in v1 | Prevents buy/sell cycle gaming |
| Price oracle | None — no USD normalization | Eliminates oracle manipulation vector |
| Scarcity function | x = T/S_emission only | Pure on-chain, no external dependency |
| Revenue split | 70% partners / 30% stakers | Partners drive demand, stakers provide liquidity |
| Staker rewards | Time-weighted (anti flash-stake) | Prevents capital efficiency exploits |
| Partner status | Rolling EMA with tier multipliers | Smooth, manipulation-resistant |
| Launch policy | No presale, no ICO, no private sale | Fair launch, treasury seeds LP |
| Team vesting | 1-year cliff, 4-year linear | Standard alignment |

---

## In-Progress Decisions

| Decision | Options | Status | Date Raised |
|----------|---------|--------|-------------|
| **Managed Partner / Platform Manager architecture** | A→B hybrid (WH holds `partnerOwner`, `updateOwner()` to migrate) vs. registry-level Platform Manager role | Direction: A→B hybrid agreed with Jason. Decision document to be drafted by Kin before spec changes. | 2026-03-26 |
| **Tier fast-track for enterprise partners** | Add DAO-settable `tierFloor(vault)` minimum tier for verified partners vs. keep pure EMA | Proposed by Kin. Pending Jason + Shu decision. | 2026-03-26 |
| **C2 — Reward destination** | Rewards to vault owner wallet (dev spec) vs. rewards deposited into PartnerVault (whitepaper) | Kin recommends: owner wallet. Existing review flagged. Pending Jason + Shu call. | 2026-03-24 |
| **Open Question 1** — Tier multiplier on first reward | Apply Bronze multiplier vs. flat r_base | Recommendation: apply Bronze multiplier. Lock before implementation. | 2026-03-24 |
| **Open Question 2** — Unqualified vault EMA | Zero EMA credit during unqualified period vs. retroactive credit | Recommendation: zero credit. Lock before implementation. | 2026-03-24 |
| **REGISTRATION_FEE** | Keep optional $50 fee vs. remove entirely (S_MIN is sufficient) | Recommendation: remove. Pending decision. | 2026-03-24 |
| **Vault expiry threshold** | 4 epochs (spec default) vs. 6 epochs (protocol review recommendation) | Pending Jason + Shu decision. | 2026-03-24 |
| **Phase 1 static analysis fixes** | Implement 3 items from Slither/Mythril run (nonReentrant on createVault, extract interfaces, gas benchmark) | Awaiting Jason go-ahead since 2026-03-12. | 2026-03-12 |
| **Phase 2 fuzz tests** | Proceed with Foundry invariant fuzzing | Awaiting Jason go-ahead. | 2026-03-12 |

## Completed Decisions (continued)_

## Completed Decisions

| Decision | Value | Decided By | Date |
|----------|-------|-----------|------|
| Reward rates (C1) | Whitepaper rates: Bronze 8%, Silver 10%, Gold 12% | Shu | 2026-03-07 |
| alphaBase | 0.08e18 (not 0.10e18) | Shu | 2026-03-07 |
| Tier multipliers | M_BRONZE=1.0, M_SILVER=1.25, M_GOLD=1.5 | Shu | 2026-03-07 |
| TeamVesting contract | Add to spec and build: 1yr cliff, 4yr linear, no governance override | Shu | 2026-03-07 |
| Epoch finalization | Permissionless (anyone can call). Team-run keeper/cron as ops plan | Shu | 2026-03-07 |
| Partner identity | PartnerVault address = permanent identity. owner = controller (mutable via updateOwner/Ownable2Step) | Shu | 2026-03-07 |
| Target chain | Base (EVM) | Shu | 2026-03-06 |
| PartnerNFT | Removed from v1. No NFT. | Shu | 2026-03-06 |
| Upgradeability | PSRE immutable. Peripheral contracts versioned. RewardEngine UUPS+multisig+timelock early phase | Shu | 2026-03-06 |
| Genesis liquidity | Base-native, treasury-only LP seeding from Bootstrap Liquidity bucket. Exact price/depth TBD | Shu | 2026-03-07 |
| Website stack | Vite 7 + React 19 + TypeScript + Tailwind v4 + Framer Motion + Three.js vanilla. NOT Next.js (GitHub Pages CDN issues). Scaffold in projects/prospereum-site/ | Jason via Shiro handoff | 2026-03-09 |
| Founder vesting | Sablier (not custom TeamVesting.sol). Founder tokens held in Founder Safe, streamed via Sablier. TeamVesting.sol removed from mainnet deploy. | Shu | 2026-03-12 |
| D4 — Genesis LP | PSRE/USDC on Uniswap v3. Launch price: $0.10/PSRE. Liquidity: $40K ($20K USDC + 200K PSRE from treasury). Fee tier: 1%. Price range: $0.04–$0.50. | Shu | 2026-03-12 |
| LP lock | Genesis LP NFT locked for 24 months via Unicrypt (app.uncx.network). Locked from Treasury Safe. | Shu | 2026-03-12 |
| Multisig setup | Three wallets required before mainnet: (1) Founder Safe — Jason + Shu, controls governance/upgrades. (2) Treasury Safe — Jason + Shu, controls PSRE treasury + LP. (3) Ops wallet — Jason EOA, day-to-day keeper/gas. | Shu | 2026-03-12 |

---

## ✅ SPEC APPROVED & FROZEN — 2026-03-27

**Shu approved the v3.2 spec and whitepaper on 2026-03-27.**
**Jason is aware. Shu authorized contract build to proceed without waiting for Jason's separate approval on this step.**
**Dev spec:** `projects/prospereum/prospereum-dev-spec-v3.2.md` (frozen)
**Whitepaper:** `projects/prospereum/prospereum-whitepaper-v3.2.md` (frozen)

Contract rebuild begins immediately. Any spec changes after this point require Shu + Jason approval.

---

## Completed Decisions — v3.2 Design Session (2026-03-18 to 2026-03-27)

| Decision | Value | Decided By | Date |
|----------|-------|-----------|------|
| Reward metric | cumS high-water-mark ratchet: `cumS(t) = max(S_eco(t), cumS(t-1))`. Replaces gross cumBuy. | Shu | 2026-03-21 |
| Anti-compounding formula | `effectiveCumS(t) = cumS(t) - cumulativeRewardMinted(t)`. Reward PSRE excluded from cumS calculation. No provenance tagging needed. | Shu | 2026-03-25 |
| Initial buy earns zero | S(N) (vault creation buy) sets baseline, earns no reward. Only growth above S(N) earns. | Shu | 2026-03-21 |
| First qualification condition | First reward only paid when cumS(M) > S(N) for any M > N. First reward = r_base × (cumS(M) - S(N)). | Shu | 2026-03-22 |
| Vault bond | ELIMINATED. Replaced by un-rewarded initial buy (irrecoverable swap fees serve as entry cost). | Shu | 2026-03-22 |
| Reward vesting | ELIMINATED. Replaced by first qualification condition. | Shu | 2026-03-22 |
| Distribution reward | ELIMINATED. Distribution to customers earns no direct protocol reward (indirect commerce incentive sufficient). | Shu | 2026-03-21 |
| CustomerVault architecture | Partner deploys CustomerVaults on behalf of customers. Customers are blockchain-agnostic. CustomerVault balances included in S_eco. | Shu | 2026-03-21 |
| CustomerVault gas | Partner pays CustomerVault deployment gas (cost of running rewards program). | Shu | 2026-03-25 |
| S_min | $500 USDC minimum initial buy to create a PartnerVault. USDC-denominated (not PSRE) to avoid price volatility. | Shu | 2026-03-25 |
| Vault expiry | 52 epochs (~1 year) of zero cumS growth. Governance sends off-chain notification before deactivation. | Shu | 2026-03-25 |
| Tier multipliers (corrected) | M_BRONZE=0.8e18, M_SILVER=1.0e18, M_GOLD=1.2e18. Effective rates: 8%/10%/12%. (Corrected from 1.0/1.25/1.5 mismatch.) | Shu | 2026-03-25 |
| Enterprise vault management | NOT in protocol. WealthHealth Olympus builds service layer on top. Prospereum stays simple — partnerOwner can be any address. | Shu + Jason | 2026-03-26 |
| Tier floor for enterprise | None. Every partner earns their tier via EMA regardless of platform or commitment size. Protocol is fair and consistent. | Shu | 2026-03-26 |
| Primary anti-spam mechanism | Reward qualification conditions (no reward on S(N), cumS(M)>S(N) required). NOT the scarcity cap. | Shu | 2026-03-26 |
| External audit | Yes, required before mainnet. Cantina private review, budget $5-8K. Outreach submitted 2026-03-26. | Shu | 2026-03-26 |
| Launch target | Mainnet ~April 4-7, 2026. Base Sepolia testnet March 28 (post v3.2 rebuild). | Shu | 2026-03-26 |
| v3.2 contract rebuild | Full rebuild required. v2.3 contracts (deployed on Base Sepolia) are superseded. Rebuild starts after Jason + Shu approve v3.2 spec. | Kin | 2026-03-26 |

## Design rule — signature-agnostic authorisation (PSRE post-quantum plan v1 §4 A2; 2026-12-10)

| Decision | Value | Rationale | By | Date |
|----------|-------|-----------|----|------|
| Vault and member authorisation | Vaults identify partners and members by address; signature validation is the account's job. Every authorisation path in PartnerVault, CustomerVault, PartnerVaultFactory, StakingVault and RewardEngine is an `msg.sender` address comparison — no `ecrecover`, no EIP-712, no ERC-1271 call, no ERC-20 permit on PSRE, no EOA-only guard (the only `code.length` checks are RewardEngine's must-be-contract guards). The caller's own account — an injected EOA wallet, a Safe, an ERC-4337 smart account, later an EIP-8141 native account — decides the signature scheme; no PSRE contract verifies a signature itself, ever (plan §4 A3). The partners page / SDK must support connecting a smart account, not only an injected EOA wallet. | A post-quantum wallet or account works on the day a vendor ships one, with no contract change and no token migration. Pinned by `test/SignatureAgnostic.t.sol` (a contract account with no signature logic acts as partner end to end and as member; a future EOA-only check or signature path fails those tests). | Fire (plan v1, 8 Dec 2026); Shu's review pending | 2026-12-10 |
| Gasless / sponsored / delegated flows | Gasless or delegated flows, if we ever want them, go through an ERC-4337 bundler / paymaster or EIP-8141 when live, not through our own permit or meta-transaction code. Rule: no custom signature verification in any PSRE contract, ever. Adding ERC-1271 would only be needed if a contract of ours had to verify an off-chain signature; none does and none should. What the contracts already permit: because every authorisation path is an `msg.sender` address comparison (row above), a paymaster-sponsored UserOperation from a smart account arrives at PartnerVault / CustomerVault / StakingVault / RewardEngine as an ordinary call from that account's address and is indistinguishable from any other call — no contract change is needed to support sponsorship. What the SDK and partners page must never do: no ERC-20 permit, no meta-transaction relay, no reading or forwarding of a user's signed message; a bundler / paymaster is a partners-page integration choice, outside the protocol and outside the SDK's identity model (identity = the connected address). | Sponsorship without protocol code keeps the signature-agnostic rule intact: the account decides the scheme, the paymaster pays gas, the contracts see an address. Any permit / meta-tx path would put a signature scheme into our contracts and make a post-quantum migration a contract change again. Pinned by `test/SignatureAgnostic.t.sol` (a contract account with no signature logic acts as partner and member; the same path a bundler would call). | Fire (plan v1 §4 A3, 8 Dec 2026); Shu's review pending | 2026-12-11 |
| Upgradeable proxy and timelock — kept as the escape hatch, used by nothing in this plan (PQ plan v1 §4 A4; 2026-12-12) | The redeploy keeps exactly what the deployed source has: RewardEngine is the ONLY upgradeable contract (UUPS, `contracts/periphery/RewardEngine.sol` L4 / L44) behind a 7-day timelock — `UPGRADE_TIMELOCK = 7 days` (L181); the owner (Founder Safe) proposes with `scheduleUpgrade(newImplementation)` (L311, `onlyOwner`, refuses a zero or non-contract address and a second schedule while one is pending), may withdraw with `cancelUpgrade()` (L323, `onlyOwner`), and executes through OZ `upgradeToAndCall`, which `_authorizeUpgrade` (L335, `onlyOwner`) admits only for the scheduled implementation after `upgradeTimestamp` (`RE: timelock not elapsed`), clearing the pending state so it cannot replay. The factory swap path on the same engine uses the same constant: `scheduleSetFactory` (L924, `onlyOwner`), `cancelSetFactory` (L933), `executeSetFactory` (L946, `onlyOwner whenPaused` — the engine must be paused, epochs finalised, old-factory `owedPartner` balances claimed; `clearVaultScores` L961 afterwards). PartnerVaultFactory, PartnerVault, CustomerVault and StakingVault are NOT proxies — plain contracts (`Ownable2Step` / `ReentrancyGuard`; Factory L33, StakingVault L37, PartnerVault L31, CustomerVault L28); their `setRewardEngine` (Factory L174, StakingVault L434) is a one-time, immediate, `onlyOwner` pointer set with no delay — the redeploy's own cutover path (plan D3), not an upgrade path. What this plan uses now: nothing — the PQ plan changes no contract, schedules no upgrade, swaps no factory. What would change for a new account standard: an interface on RewardEngine, scheduled and executed through the same 7-day timelock by the same owner; the four plain contracts would be redeployed (as this redeploy does), never upgraded in place. Source vs plan §4 A4: no discrepancy — the plan's "RewardEngine UUPS proxy with the 7-day upgrade timelock and the factory swap path with the same timelock" is what L181 / L311–L340 / L924–L955 say; the one precision added here is that the Factory→engine and StakingVault→engine pointers are immediate one-shot setters, not timelocked. | Read from the deployed source on branch `pq/signature-agnostic-pinning` (main `2ac2cad` + the two pinning tests + two rules); `forge test --match-contract SignatureAgnostic` 2/2 unchanged. Shu's review pending. | Fire (prepared) — Shu's review pending | 2026-12-12 |
| Partners-page sign-in for smart-account partners — connect-wallet is address-only today; any future signed-message sign-in must verify EIP-1271 beside `ecrecover`, never EOA-only (PQ plan v1 §7 row 2, last clause; 2026-12-14) | What the sign-in assumes TODAY, read from the sources: the site v2 brief (`Site_v2_Brief.md` §PARTNERS: "Connect wallet is the partner sign-in. No username, no password, no e-mail. The connected wallet sees its own vault, its members and its rewards") and the wireframes (header `[Connect wallet]`, a CONNECTED STATE on the same page, "no new login") describe an ADDRESS-ONLY sign-in — connecting returns an address, the page reads that address's vault / members / rewards from the chain, and nothing is signed to sign in: no `personal_sign`, no `eth_sign`, no SIWE message, no server session. The SDK spec (v6 §3.14 / §3.15) says the same: identity = the connected address; nothing in the SDK reads, builds or verifies a signature. The protocol repo contains no sign-in code and no signature verification at all (`grep -rn -i 'personal_sign|signMessage|eth_sign|1271|isValidSignature|siwe' contracts src` on this branch: no match outside this file and the pinning test's comment) — the rows of 10 / 11 Dec stand. CONSEQUENCE: a smart-account partner (a Safe, an ERC-4337 account, later an EIP-8141 account) signs in today exactly as an EOA does — connect, address, chain reads — because nothing asks it for a message signature; the address-only design is already signature-agnostic and needs no change. WHAT A SMART ACCOUNT CAN AND CANNOT DO: it has no EOA private key, so it cannot produce a `personal_sign` / `eth_sign` signature that `ecrecover` resolves to its own address; a message it signs verifies only through EIP-1271 `isValidSignature(hash, signature)` on the account contract itself (a Safe answers through its owners' threshold; a 4337 account through its validation logic); a not-yet-deployed (counterfactual) account can only be verified through the ERC-6492 wrapper, and an account's address never changes across a signer rotation. THE RULE (page / SDK only — no contract change): the partners page and the SDK keep sign-in address-only by default. If a signed-message sign-in is ever added (a partner backend session, a dashboard login, an off-chain proof of control — SIWE / EIP-4361 is the expected shape), it MUST verify by `ecrecover` for an EOA AND by EIP-1271 `isValidSignature` for a contract account (ERC-6492 for counterfactual accounts if those are to sign in before deployment), choosing by `code.length` of the signer address at verification time — never an EOA-only check, never a rule that rejects a contract signer, never a server-side signature policy beyond that; the address is the identity either way, the same address the vaults know. The verification runs off-chain (page backend / SDK), never in a PSRE contract — consistent with the two rows above (no signature read anywhere in the protocol). | Keeps a smart-account partner (the post-quantum-ready case, plan §4) first-class on the page as well as in the contracts: an EOA-only sign-in would lock out exactly the accounts the plan is built for, on the day a vendor ships a post-quantum signer. Read from `Site_v2_Brief.md` + `wireframes.md` (27 Nov), SDK spec v6 (11 Dec), this branch at `87fe759`; `forge test --match-contract SignatureAgnostic` 2/2 unchanged. Mirrored as SDK spec v7 §3.16. Shu's review pending. | Fire (prepared) — Shu's review pending | 2026-12-14 |
