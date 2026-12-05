# Product lens
Score: 6/10 | Vote: FUND IF

## What is strong
- **Verifiable craft in the parts nobody sees:** Releasing **Finto — Finance Locally** under an `MIT` license with 100% offline `Drift` (SQLite), non-destructive `v1` → `v3` schema migrations, and zero backend, login, ads, or SMS permissions aligns the architecture with the user promise. From the Product lens, letting anyone inspect the code turns privacy from a slogan into a real, verifiable detail.
- **Restraint and domain sensitivity in the shipped core:** Starting with just a name and starting income gets a user inside the app in seconds. Small decisions—separating `Standard` and `One-time` incomes, hiding irrelevant percentage/frequency/end-date fields for `Gold` savings, preserving paid months during loan edits, and supporting edit/delete with undo—show genuine care for how people actually manage household money.
- **Custom Reminders fit the offline loop naturally:** Scheduling local reminders for EMI due dates, recurring bills, and savings schedules extends the core ledger into timely daily action without introducing a server, an account, or a cloud seam.

## What would kill it (the top 3, most dangerous first)
1. **The direct APK installation and update seam:** Shipping primarily via GitHub Releases APKs breaks the first five minutes for ordinary Android users. Downloading an `.apk`, bypassing Android's unknown-source/Play Protect warnings, and manually checking GitHub for updates feels technical and risky—the exact opposite of a calm personal finance tool. Maintaining both a GitHub APK and an optional Google Play Store listing also risks signing-key mismatches or fragmented update paths if users try to switch channels.
2. **An undefined "AI Analysis & Suggestions" feature breaking focus or trust:** The brief notes AI spending insights and savings suggestions "planned to align with offline/local-first privacy," without defining how it works in the user's hands. Routing data to a cloud model would destroy the zero-backend promise; bundling an on-device model risks heavy APK bloat, battery drain, and vague commentary on sparse manual entries; and labeling basic rule-based math as "AI" would undercut open-source credibility.
3. **Unfinished data continuity and feature sprawl:** The product already covers multi-income, daily and recurring spends, EMI schedules, and four savings types (`Personal Bank`, `RD`, `FD`, `Gold`). Pushing ahead with AI insights and reminders while **Encrypted Local Backup / Export** is still on the upcoming list leaves the biggest ownership gap open—if a user loses or switches phones, their entire local ledger is trapped—while adding more surface area to an already busy dashboard.

## The questions I would ask the founder
- **What is Finto in one sentence?** Is the primary promise a 3-second daily spend book, a monthly EMI and cashflow planner, or a full offline household ledger—and what on the dashboard would you cut to make that answer unmistakable?
- **What do the first five minutes feel like for a non-developer?** If someone discovers Finto and hits a GitHub Releases page and Android sideloading prompts, where does the trust break before they ever reach onboarding?
- **What exact experience does "AI Analysis & Suggestions" deliver that clean, deterministic math cannot?** How big is the APK with it, does it run 100% offline without heating the phone, and can the user turn it off completely?
- **Why isn't Encrypted Local Backup / Export shipping before AI?** What happens the day a loyal user buys a new Android phone and wants their `Drift` history, loans, and savings moved cleanly?
- **How do GitHub APK users get updates without losing data?** Will there be an in-app update notice, F-Droid/Obtainium support, or a unified signing strategy with the optional Google Play Store listing?

## If FUND IF: the conditions
1. **Ship Encrypted Local Backup / Export before AI:** Close the device-switch seam first with a simple, reliable encrypted export and restore flow so offline-first never means fragile.
2. **Keep Google Play Store (or a frictionless store channel) first-class alongside GitHub Releases:** Treat the GitHub `MIT` APK as the verifiable power-user channel, not the only door, and ensure consistent app signing and clear release/update paths so ordinary users never hit a broken install seam.
3. **Cut or strictly earn the AI scope:** Start from the user insight ("Where did my balance go this month?" / "Am I ready for upcoming EMIs?"). Ship fast, honest, deterministic local insights first; only add an on-device model if it stays lightweight, measurably better than plain rules, 100% offline, and optional.
4. **Protect the core hierarchy as Reminders land:** Keep `Monthly Spending` (`Income` & `Balance` + `+` spend entry) as the clear center of gravity so reminders, loans, savings, and insights support the daily habit instead of crowding it.
