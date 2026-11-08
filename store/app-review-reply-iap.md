# Reply to App Review: Guideline 2.1(b), IAP error (1.0, build 8)

Select build 8 on the version page, then paste this in App Review › reply and click "Update Review" / resubmit.

---

Hello, and thank you for the details.

We found the cause: the purchase sheet was started without the app's window scene, which can fail when the iPhone app runs on iPad. Build 8 now starts purchases through SwiftUI's purchase action, so the payment sheet is shown in the app's own scene. We also confirmed that the Paid Apps Agreement, banking and tax information are active, and that all three products (Premium Monthly, Premium Yearly with a 7-day free trial, Premium Lifetime) are submitted with this version.

To test: open the Premium screen (last onboarding page, or Settings › Lemha Premium), choose a plan and tap the purchase button.

Thank you,
Berke Gençkaya
