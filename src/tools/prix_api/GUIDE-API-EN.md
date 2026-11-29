# Creating your Blizzard API key (Advanced mode)

Shadsun Gold Lens · app 1.8.0 · Created by Shadsun. French guide: [GUIDE-API.md](GUIDE-API.md).

You only need this guide for the app's **Advanced** mode. The **Simple** mode (Forever AH) needs no account. The app contains the same guide, screen by screen: setup step 2, **"How do I get my key? (step by step)"**.

Time needed: about 5 minutes. Free.

## Steps

1. Open **https://develop.battle.net** and click **Log In** (top right). Sign in with your usual Battle.net account. If it asks for a security code (authenticator or SMS), enter it.
2. The first time, read and accept the **API Terms of Use**.
3. Click **API Access** (top menu), then **Create Client**.
4. Fill in the form:
   - **Client Name**: `Shadsun Gold Lens`
   - **Redirect URLs**: leave empty. If the form refuses, enter `https://localhost`
   - **Service URL**: leave empty, or tick "I do not have a service URL"
   - **Intended Use**: `Personal use: WoW Forever auction house prices for an add-on.`
5. Click **Save**. The page shows **Client ID** and **Client Secret**.
6. In the app (setup step 2, Advanced mode), paste the **Client ID** and the **Client Secret** into their fields, then click **"Test the source"**. A green message confirms the key works.

The secret is sometimes shown only once. If you lose it, open your client again and generate a new secret.

## Security

The **Client Secret** is a password: never share it, never send it in any message (not even to the author of the add-on). The app stores it in the **Windows Credential Manager**, never in a file. Each player creates their own key.

## Command line (older tool)

The `.bat` files and the `sgl_prix_api.py` command-line commands (identifier, verifier, scheduled task) are still available for advanced users. Their step-by-step guide is in French: [GUIDE-API.md](GUIDE-API.md), steps 3 to 8. Their messages follow the Windows display language.
