# Caffino Roast Club

This is the V5 browser prototype with a local Node backend. The Flutter app lives in the mobile folder. No AWS resources, payments, Bedrock calls or external shop notifications are involved. BrewAI uses local menu rules.

## Offline preview

Open index.html directly in Chrome. No installation is required. Use Sign in → Demo staff desk to advance a preview order. Demo orders use browser storage, which can vary for local files. Use sample data. The account button opens order history. Tap the logo to replay the intro.

## Local server on Windows

Use Node 24. Open CMD in the extracted folder. The first command downloads the packages once. The second starts the local server and creates orders.db.

    npm ci
    node server.js

Open http://localhost:8080/ in Chrome. Guest pickup orders now persist in SQLite. The server recalculates prices. Guest history is linked to an eight-hour session and becomes unavailable after a server restart. Google members can retrieve their own saved history after signing back in. Offline preview orders and database orders are separate.

## Google sign-in and staff access

1. In Google Cloud Console configure Google Auth Platform branding and audience. Add your test users when required.
2. Create a Web application OAuth client. Add http://localhost and http://localhost:8080 as authorized JavaScript origins. Use localhost throughout.
3. Stop the server with Ctrl+C and run these commands in CMD with your own values. Use an owner Gmail or Google Workspace email. Never put a client secret in the page.

    set "GOOGLE_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com"
    set "SHOP_EMAIL=YOUR_OWNER_ACCOUNT@gmail.com"
    node server.js

4. Open http://localhost:8080/ and select Sign in. Google requires internet access. The server verifies the ID token and checks the email before granting staff privileges. Use the owner's account to open the staff desk. A guest can submit orders from a separate private browser window. Use Refresh to check order progress.
5. Select Received → Brewing → Ready → Collected. Each collected order counts as a stamp. The passport resets after ten stamps. There is no automatic discount.

Setup guide https://developers.google.com/identity/gsi/web/guides/get-google-api-clientid
Verification guide https://developers.google.com/identity/gsi/web/guides/verify-google-id-token

## Scope

This is a localhost development build. Keep the server on loopback. No production hosting, payment processing, stock control, public access or mobile OAuth credentials are configured. Do not publish the database. The single HTML file embeds fonts, artwork and menu data. Edit menu.json and the matching menu array inside index.html together. The server uses menu.json for pricing. package-lock.json pins dependencies. Font licenses are embedded in the HTML.
Select Account → Preview a shop name to try a brand in the splash and header. This applies to the current browser only.
