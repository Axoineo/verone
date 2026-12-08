# M2 build server: options and costs

Status: **decided** on 2026-11-29: the owner started a Google Cloud free trial ($300 of
credit for 90 days) on their own account. M2 runs on it (`phases/m2.md`).

## Credit used

| Date | Used | Of | Notes |
|---|---|---|---|
| 2026-12-01 | ₹1,698 (about 6%) | ₹28,569 trial credit | three days: first full build (16 h), about 15 incremental builds, test boots; machine off when idle |

## What the build needs

M2 builds Verone Phone from LineageOS 24 (Android 17) source (D-018, D-022). The owner's
laptop (8 GB of memory, 77 GB free on `/home`) cannot do it.

| Need | Amount | Source |
|---|---|---|
| Memory | 64 GB recommended for LineageOS 21 and later; less works but builds slower | LineageOS wiki, "Building for Emulator/AVD" |
| Disk | 400 GB for LineageOS 21 and later (source, build output, ccache) | same page |
| Processor | the more cores, the faster; 16 to 32 is a sensible range | general guidance |
| Network | the source is roughly 100 GB or more to download once | estimate |

How long a build takes is not known yet. The first one includes the source download and a
full build. The only honest estimate is "hours". Later builds reuse the cache and are
faster. M2's first task measures it.

## Options found on 2026-11-27

Prices come from provider pages and third-party price listings found on 2026-11-27.
**They must be checked on the provider's own page before paying.** None was confirmed
directly.

| Option | Example | Price as found | Billing | Fits when |
|---|---|---|---|---|
| **Cloud machine, by the hour** | 32 vCPU, 64 GB: Google Cloud spot (c2d-highcpu-32 about $0.57/h; n4a-highcpu-32 about $0.34/h), DigitalOcean CPU-optimized (about $1.00/h), Vultr (about $0.95/h, listing possibly stale), Azure (about $1.07 to $1.35/h) | about $0.35 to $1.35 per hour, plus about 500 GB of disk kept between builds | per hour or second; disk per month | builds now and then; stop the machine between builds |
| **Dedicated server, by the month** | Hetzner AX42 (64 GB) about €97/month plus €49 set-up; Hetzner AX102 (16 cores, 128 GB) about €257/month plus €129 set-up (prices read on 2026-10-31 by a third party; Hetzner changed prices three times in 2026) | about €97 to €257 per month | monthly, one-off set-up fee | building almost every day for weeks |

Spot machines (Google's cheapest) can be taken back by the provider during a build; the
build then resumes from its cache, but loses time.

### Free credits (checked 2026-11-29)

| Option | What it gives | Fits? |
|---|---|---|
| **Google Cloud free trial** | $300 of credit for 90 days for a new customer; no GPUs and no quota increases during the trial; one guide says at most 12 processor cores at once (not confirmed on Google's own pages) | **Yes, likely.** A machine with 8 cores and 64 GB plus a 500 GB disk fits the trial's limits. Builds are slower than on 32 cores, but the credit should cover M2's first builds. One trial per customer. |
| **Google Colab (free)** | about 12.7 GB of memory and 107.7 GB of disk (seen in the owner's account on 2026-11-29), usually 2 processor cores; limits are not published and change | **No.** Too little disk (LineageOS needs about 400 GB) and memory (64 GB recommended), very slow with 2 cores, and the disk is wiped when the session ends. Colab's rules forbid using several accounts to get around its limits, and two accounts cannot be joined into one bigger machine anyway. |

## Rough cost of M2

These are estimates, to be replaced by real numbers after the first build.

- **One full build** on a 32-core cloud machine: perhaps 4 to 8 hours including the first
  download, so roughly **$3 to $10** at the hourly prices above, plus the disk.
- **Keeping a 500 GB disk** between builds: in the order of **$25 to $60 per month**,
  depending on the provider and disk type.
- **M2 as a whole** (adapting redroid's device files to LineageOS, A-26) means many builds
  over some weeks. By the hour that is likely **tens of dollars per month**. If builds run
  daily, a monthly dedicated server can be cheaper and simpler.

## Recommendation

1. Start on the **Google Cloud free trial** (one account, the owner's), with a machine of
   up to the trial's core limit, 64 GB of memory and a 500 GB disk, stopped whenever no
   build runs. If the trial is not available, start **by the hour** on one provider the
   same way. Either is the cheapest way to learn the real build time.
2. After the first builds, compare the real monthly bill with a dedicated server, and
   switch if building has become daily.
3. A region near the owner (India) keeps downloads of finished images to the laptop fast.

## What the owner does, and what agents do

- **Owner:** chooses the provider and the budget, creates the account, adds a payment
  method and sets a spending limit or alert. Agents never create accounts, enter payment
  details or start paid machines without the owner's explicit go-ahead.
- **Agents, after that:** write the build recipe (M2 task list), and run builds only on a
  machine the owner has created and approved, within the budget the owner set.

## Starting and stopping the machine

Agents start and stop `verone-build` by command (owner's request, 2026-12-08), with the
Google Cloud tool the owner installed and signed in to on the laptop
(`~/google-cloud-sdk/bin/gcloud`; it is not on the command path):

```bash
~/google-cloud-sdk/bin/gcloud compute instances start verone-build --zone asia-south1-a --quiet
~/google-cloud-sdk/bin/gcloud compute instances describe verone-build --zone asia-south1-a \
  --format='get(networkInterfaces[0].accessConfigs[0].natIP)'
```

The second command prints the machine's address, which can change at each start. To stop:
`sudo systemctl poweroff` over SSH at the end of each session, or
`gcloud compute instances stop verone-build --zone asia-south1-a`. The machine runs only
while a task needs it.

## Copying a new image to the laptop

The connection from the owner's laptop to the machine runs at about 1 MB/s and is reset
every few minutes, so the compressed image (1.5 GB) takes about 25 minutes with retries.
Between two builds only a few files change, so keep the image uncompressed on both sides
(`lz4 -dc` gives a 2.7 GB tar) and let rsync send only the differences: on 2026-12-08 it
sent 43 MB of changes (14 MB over the network) in a few seconds. Leave out `--partial`,
so that an interrupted copy keeps the old file as the base for the next try, and check
the SHA-256 afterwards.

```bash
rsync -z --timeout=60 --stats -e "ssh -i ~/.ssh/verone_build" \
  verone@ADDRESS:verone-phone-user.tar ~/verone-m209/verone-phone-user.tar
```

## Sources

- LineageOS, "Building for Emulator/AVD": <https://wiki.lineageos.org/emulator>
- Google Cloud spot VM prices: <https://cloud.google.com/spot-vms/pricing>
- DigitalOcean droplet prices: <https://www.digitalocean.com/pricing/droplets>
- Vultr prices: <https://www.vultr.com/pricing/>
- Azure prices (aggregator): <https://cloudprice.net/>
- Google Cloud free trial: <https://docs.cloud.google.com/free/docs/free-cloud-features>;
  the 12-core limit is from a third-party guide, <https://www.cyberexcuse.org/google-cloud-free-tier-guide/>
- Colab rules: <https://research.google.com/colaboratory/faq.html> (disallowed activities
  include working around limits with multiple accounts; limits are not published)
- Hetzner 2026 prices (third party): <https://agentdeals.dev/hetzner-pricing-2026>,
  <https://agentdeals.dev/vendor/hetzner>, <https://wz-it.com/en/blog/hetzner-cloud-vs-dedicated-server/>
