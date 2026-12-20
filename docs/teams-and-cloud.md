# Teams & Guppi Cloud

Guppi Cloud lets your team see your rigs, runs, dashboards and docs from
anywhere, and lets you send a link to a run. It's optional: a rig works on its
own.

![Runs travel from your rig to Guppi Cloud, and on to your team and anyone you send a link](images/share-team.svg)

## Sign up

1. Go to [app.guppidev.com](https://app.guppidev.com) and click **Create an account**.
2. [Link a rig](install.md#link-a-rig-to-guppi-cloud) so its runs show up there.

## Create an organization

An organization is your team's shared space. Rigs outside one are yours alone
(Personal).

1. Open **Settings** from the profile menu (top right).
2. Under **Organizations**, click **New organization**.
3. Enter a **Name** and a **URL** (`guppidev.com/<url>`), then click **Create**.

Switch between Personal and your organizations from the profile menu.

## Invite people

1. In **Settings**, pick the organization under **Organizations**.
2. Choose **Member** or **Admin**. To limit the invite to one person, enter
   their email.
3. Click **Invite**, then **Copy link**, and send it.

They sign in through the link and join. Each link works once.

| To | Who can | Where |
| --- | --- | --- |
| Invite, see **Pending invites**, revoke one (×) | Owner, admin | Organization settings |
| Change a member's role | Owner | The role menu on the member |
| Remove a member (×) | Owner (anyone), admin (members only) | The member's row |
| **Rename organization** | Owner, admin | Organization settings |
| Bring a rig in (**Move here**) | Whoever linked the rig | **Rigs** in Organization settings |
| **Leave** | Any member | Organization settings |
| **Delete organization** | Owner, after typing its name | Organization settings |

## What you can share

| What | Who sees it |
|---|---|
| Dashboards, data views, docs, tests and runs | Every member of the organization |
| A data view, or a run in one, through **Share** › **Copy link** | Anyone with the link, no sign-in ([Share what you see](telemetry.md#share-what-you-see)). From a local hub, only people who can reach it. |
| A doc | Members; for anyone else, paste it with **Copy doc** ([Docs](docs-pages.md#share-it)) |

Every member sees everything; there's no view-only role. For someone who should
only look, send them a data view link or a copied doc. To stop everyone
changing a rig's settings, run `guppi control deny` on its box
([guppi control](cli.md#choose-the-hub-and-allow-control)).

To watch a rig away from the bench, open the app on your phone
([On your phone](telemetry.md#on-your-phone)).

## Manage rigs

Click the rig name in the header and choose **All rigs**.

| To | Do |
| --- | --- |
| Link a rig | Paste the link `guppi rack` prints, or its claim code, and click **Link**. See [Install](install.md#link-a-rig-to-guppi-cloud). |
| Rename | Hover the rig's name and click the pencil. |
| Change its icon | Click the icon beside the name. |
| Give it to another organization or person | **Transfer**: pick an organization or enter an email. Its data goes with it. |
| Unpair | In the header's rig menu, hover the rig and click ×. Switch to another rig first. |
| See if it's up | The pill reads **Online**, **Offline**, **Restarting**, **Shutting down** or **Stopped**. |
| Refresh a stale instrument list | **Check again** |

## Account activity

**Settings › Security › Account activity** lists every rig linked, box key
given and CLI signed in through a link, and rigs linked into an organization
you run. Each entry says how to undo it if it wasn't you.

A run records who started it; one started from the CLI also shows the computer
and login. `guppi keys activity <id>` lists what a key or AI app changed.
Other setting changes aren't recorded per person.
