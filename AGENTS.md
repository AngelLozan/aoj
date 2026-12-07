# AGENTS.md

Rules for coding agents working on this repo (theartofjaleh.com, Rails 7 on a DigitalOcean droplet).
Read this before changing assets or writing deploy steps.

## Images and static files

- Put images in `app/assets/images/` (NFT artwork: `app/assets/images/NFT/`). Sprockets fingerprints them and the
  droplet serves them at `/assets/<fingerprinted name>`.
- **Never put files in `public/`.** On the droplet, nginx sends every request to Rails and Rails does not serve
  `public/` (`RAILS_SERVE_STATIC_FILES` is not set). A file in `public/` returns 404 in production even though it
  works locally. (PR #83 put the Tezos image in `public/assets/` and it 404'd.)
- JavaScript (webpack, `app/javascript`) cannot import images. Pass the URL from the ERB view with `asset_path` as a
  Stimulus value, e.g. `data-nfts-tezos-image-value="<%= asset_path('NFT/LoveOfCommunity.jpeg') %>"`, and read
  `this.tezosImageValue` in the controller.
- Size images for the web: about 1600 px wide JPEG, under 1 MB. Never commit multi-MB originals (the 68 MB PNG in
  PR #83 is now in git history forever).

## Deploying to the droplet

The README "Clean Redeploy" section is the source of truth. Exact commands, in this order:

```
ssh root@<droplet>                 # or the `aoj` host alias
sudo -i -u rails                   # bundle, yarn and precompile run as the rails user, never root
cd /home/aoj
git fetch origin && git pull --ff-only
bundle install
yarn install                       # Yarn 4 via Corepack (see README "Yarn"); Node >= 20.19.0
RAILS_ENV=production bundle exec rails assets:precompile
exit                               # back to root for the service restart
systemctl restart rails.service
```

nginx does not need a restart for code or asset changes.

## Verify after deploy (required)

Check the exact thing the change was for, not just the home page:

```
curl -sI https://www.theartofjaleh.com/ | head -1                       # 200
curl -s https://www.theartofjaleh.com/nfts | grep -o 'tezos-image-value="[^"]*"'
curl -sI "https://www.theartofjaleh.com<path printed above>" | head -1  # 200, image/jpeg
```

Then open the page in a private window and check the image shows. If an asset returns 404, the file is in the wrong
folder or precompile did not run as the rails user.
