# Board Summary: Finto — Finance Locally (Open-Source + Upcoming AI & Reminders)

**Vote:** 3 FUND IF, 0 PASS | **Average Score:** 5.3 / 10 (Offers 6, Monopoly 4, Product 6)

## Shared Risks (Raised by Multiple Members)
1. **Direct APK sideloading & update friction** *(All 3 lenses)*: Relying on GitHub Release APKs forces everyday Android users through "unknown sources" / Play Protect prompts and manual updates, while splitting GitHub vs. Google Play risks signing-key mismatches.
2. **`MIT` open-source value-capture & copycat risk** *(Offers #1, Monopoly #1–#2)*: Releasing the full Flutter + Drift app under `MIT` lets copycats rebrand and upload ad-filled clones to Google Play in weeks while leaving Finto with no clear revenue mechanism unless the **Finto** brand and a Play Store convenience/pro stack are separated from the raw code.
3. **Undefined "AI Analysis & Suggestions" risk** *(All 3 lenses)*: Cloud AI breaks the zero-backend privacy promise; bundling an on-device model bloats the APK (`60.5MB` base already) and drains mid-range phones; labeling basic rule-based tips as "AI" hurts open-source credibility.
4. **Encrypted backup & phone-switch seam still open** *(Offers Q3, Product #3)*: Shipping AI and Reminders before **Encrypted Local Backup / Export** leaves users exposed to losing their local SQLite ledger when changing phones.

## Disagreements Across the Board
- **Whether open-source helps or hurts:** The Offers (6/10) and Product (6/10) lenses see `MIT` open-source as massive trust proof ("verify it runs 100% locally"), whereas the Monopoly lens (4/10) warns it removes technical defensibility completely unless the **Finto** brand, Play Store listing, and curated local AI assets stay distinct.
- **How to deliver AI:** The Product lens urges starting with fast, honest deterministic insights first and making any on-device model strictly optional; the Monopoly lens views genuinely private on-device AI across local `Drift` records as Finto's only potential 10x technical wedge over cloud rivals.

## Merged Conditions Checklist
- [ ] **Ship Encrypted Local Backup / Export before AI** so users can move phones safely without losing local SQLite data.
- [ ] **Keep Google Play Store (and/or F-Droid / Obtainium) alongside GitHub Releases** with consistent release signing so non-technical users don't hit sideloading or update walls.
- [ ] **Define the commercial & brand boundary under `MIT`:** Keep the **Finto** brand/trademark and Play Store listing distinct from the `MIT` source, and decide clearly whether Play Store carries a paid convenience/pro unlock or stays community/sponsor-supported.
- [ ] **Scope AI Analysis & Suggestions cleanly:** Start with lightweight, transparent on-device financial insights (burn-rate, category spikes, EMI readiness) without bloating the base APK; keep any LLM weights opt-in and 100% offline.
- [ ] **Ship Custom Reminders next** (local notifications for EMI due dates, recurring bills, and savings schedules) while keeping Monthly Spending + `+` entry as the home screen's center of gravity.

## Strongest Version of This Business
**Finto — Finance Locally** succeeds when **GitHub (`MIT`)** serves as the verifiable privacy proof and technical community hub, **Encrypted Local Backup + Custom Reminders** ship next to make the daily offline habit reliable, **Google Play / F-Droid** remove sideloading friction with a unified signing key, and **AI Analysis & Suggestions** stays fast, lightweight, and strictly on-device—giving Indian Android users a trustworthy pocket ledger that helps them stay ahead of spends, EMIs, and savings without ever touching a server.
