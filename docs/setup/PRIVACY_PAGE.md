# Publish the privacy page

The privacy policy has a public web page, `site/privacy/index.html`. This guide
puts it online at an address you choose. It takes about ten minutes. Nothing
secret goes into the repository.

## Before you start

- The policy in `docs/PRIVACY.md` still has lines marked **OWNER** (your name
  and contact, regions, log days, the ICO fee). Fill them in and update the page
  first (see "When the policy changes"). The policy says not to publish it until
  they are filled in.
- You need a Cloudflare account that holds your domain, and Node 24 on your
  computer.

## 1. Choose the address

Pick a name on a domain you own, for example `privacy.example.com`. This is the
address you will give to the app stores and to the app (`PRIVACY_POLICY_URL`).
Do not use the private preview address: it asks for a sign-in.

## 2. Deploy the page

From the repository, in the `backend` folder:

```bash
cd backend
npx wrangler login
npx wrangler deploy --config wrangler.privacy.toml
```

`wrangler login` opens a browser so you sign in as yourself. No token is
written into the repository. The deploy makes a Worker called
`sidequest-privacy`. It has no public address yet.

## 3. Attach your address

In the Cloudflare dashboard: Workers & Pages, open `sidequest-privacy`,
Settings, Domains & Routes, Add, Custom Domain. Type the name from step 1 and
save. Cloudflare makes the DNS record for you.

If you prefer to keep it in the file, add this line to
`backend/wrangler.privacy.toml` below `preview_urls` and deploy again:

```toml
routes = [{ pattern = "privacy.example.com", custom_domain = true }]
```

Use your own name in place of `privacy.example.com`. A test checks that the
file has no route until you add one, so change `backend/test/privacy_page.test.ts`
in the same step.

## 4. Check that anyone can open it

Open the address with `/privacy/` on the end in a private browser window on
your phone, where you are not signed in to anything. You should see the policy
at once, with no sign-in screen. You can also run:

```bash
curl -sI https://privacy.example.com/privacy/ | head -n 1
```

It should print `HTTP/2 200`. A `302` or `403` means a sign-in rule (Cloudflare
Access) covers the address. Remove it for this name.

Then set `PRIVACY_POLICY_URL` to that address (it must start with `https://`)
in `config/staging.json` and `config/production.json`, and rebuild the app. The
Profile screen then shows a 'Privacy policy' row under 'Delete my data' that
opens the page in the phone's browser. With the setting empty, or an address
that is not https, the row is hidden.

## When the policy changes

1. Edit `docs/PRIVACY.md`.
2. Make the same change in `site/privacy/index.html`. The page is plain HTML:
   no scripts, no outside fonts or images, and links only to addresses the policy
   names.
3. Run `bash backend/checks.sh`. The test `privacy_page.test.ts` fails if the
   date, a heading or a link no longer match.
4. Deploy again with the command in step 2. The page changes only when you do
   this, so a merge alone does not update it.
