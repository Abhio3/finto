# Pricing Strategy: ArthaBook (Google Play Store Only)

> Note: Based on 20 simulated buyers (`founder/panel/results.md`) and Van Westendorp analysis (`founder/pricing-curve.md`). Simulated answers pick what to test—they are not proof of real conversion. `/founder-competitors` and `/founder-cfo` have not been run yet, so competitor Play Store prices and unit-economics break-even are not yet benchmarked.

## 1. Recommended Play Store Price
- **Acceptable Range (Van Westendorp):** **₹31 to ₹299**
  - **PMC / OPP:** ₹31 (median "too cheap": ₹29)
  - **IPP (Indifference Price Point):** **₹99.40** (median "a bargain": ₹99)
  - **PME:** ₹299.36 (median "getting expensive": ₹249; median "too expensive": ₹499)
- **Recommended Price:** **₹99 to ₹149 one-time Play Store In-App Purchase ("Lifetime Pro")**, with **₹99** as the lowest-friction entry point (matching the ₹99.40 IPP) and **₹149** as the standard target price.
- **Why:**
  - Zero ongoing backend/server cost (`₹0/user`) means after Google Play's 15% service fee (first $1M annual revenue), net proceeds are **~₹84 per ₹99 unlock** or **~₹127 per ₹149 unlock**.
  - `0 / 20` simulated buyers wanted to pay ₹149 *in month one* before proving they will stick with manual logging, confirming that **freemium + delayed one-time unlock** (triggered when users hit backup/export or multi-goal limits after building the habit) is far stronger than an upfront paywall.

## 2. Price Ladder (Good / Better / Best)
- **Free Core (Good — ₹0 forever, ad-free):**
  - Daily spends, multi-income (`Standard` & `One-time`), monthly balance, up to 2 active loans and 2 savings plans.
  - Purpose: Zero-friction 15-second onboarding and habit formation.
- **Lifetime Pro (Better — ₹99 launch / ₹149 standard, one-time IAP):**
  - 1-tap encrypted local backup & restore (save/share to Files or user's own Google Drive), CSV/PDF monthly & tax exports, unlimited loans & savings plans (`Bank`, `RD`, `FD`, `Gold`), and quick-add spend templates.
  - Purpose: Solves the #1 trust fear (losing data on phone switch) and rewards retained users.
- **Future Supporter / Power Pack (Best — ₹249 one-time, optional later):**
  - Only if desktop/Google Sheets CSV import & multi-profile ledgers are added later (sits right at median "getting expensive" ₹249).

## 3. Opening Offer
- **Founding Launch Price:** **₹99 one-time** for the first 30 days on Google Play (with a clear end date in the Play Store listing/paywall), stepping up to **₹149** afterward. No fake "was ₹999" strikethrough anchors.

## 4. What to Test with Real Buyers
1. **Price A/B Test:** Test **₹99** vs **₹149** one-time IAP inside the app (or via Play Console price experiments / two pre-launch waitlist pages) once users pass Day 14 or add their 3rd loan/savings plan.
2. **Conversion Driver Test:** Before spending on acquisition, ship a **2-second quick-add widget/template** and **1-tap backup/restore**—those were the top two blockers preventing even privacy-first buyers from converting.

## 5. Top Verbatim Objections from the Panel
1. **Habit / Month-1 Friction (P008):** *"I love that it has no ads and zero SMS permissions, so I might try the free version, but I wouldn't pay ₹149 in the first month when the free tier already covers basic spend tracking."*
2. **Free-App Comparison (P011):** *"I love that it doesn't touch SMS permissions, but the free tier already covers basic tracking and I'm not paying ₹149 in month one when free Play Store expense apps exist."*
3. **Device-Loss Risk (P009):** *"Even with encrypted local backup in Pro, if my phone gets lost or dies before I copy the file off-device, my RD, FD, Gold, and freelance records are gone."*
