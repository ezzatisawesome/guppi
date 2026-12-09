# Teams and Guppi Cloud

Share rigs with your team in an organization, and manage linked rigs and
sign-ins on guppidev.com.

## Create an organization

1. Open **Settings** from the profile menu.
2. Under **Organizations**, click **New organization**.
3. Enter a **Name** and a **URL** (`guppidev.com/<url>`), then **Create**.

Switch between Personal and your organizations from the profile menu.

## Invite people

1. In **Settings**, pick the organization under **Organizations**.
2. Optionally bind the link to an email, choose **Member** or **Admin**, and
   click **Invite**.
3. Click **Copy link** and send it.

The person signs in through the link and joins the organization.
Each link works once; an email-bound link works only for that email.

| Action | Who | Where |
| --- | --- | --- |
| Invite, see **Pending invites**, revoke (×) | Owner, admin | Org settings |
| Change a member's role | Owner | Role dropdown on the member |
| Remove a member (×) | Owner (anyone), admin (members only) | Member row |
| **Rename organization** | Owner, admin | Org settings |
| Move a rig in (**Move here**) | Whoever paired the rig | **Rigs** in org settings |
| **Leave** | Any member | Org settings |
| **Delete organization** | Owner; type its name to confirm | Org settings |

## Manage rigs

Open the rig name in the header and choose **All rigs**.

| Task | How |
| --- | --- |
| Link a rig | Paste the link `guppi rack` prints, or its claim code, and click **Link**. See [Install](install.md#link-a-rig-to-guppi-cloud). |
| Rename | Hover the rig's name and click the pencil. Data stays with the rig. |
| Change icon | Click the icon beside the name. |
| Move to another org or user | **Transfer**: pick an organization or enter an email. Data goes with it. |
| Unpair | Rig name in the header, hover another rig, click ×. |
| Is it up? | The pill reads **Online**, **Offline**, **Restarting**, **Shutting down** or **Stopped**. |
| Instrument list stale | **Check again** asks the rig for its configuration. |

## Account activity

**Settings › Security › Account activity** lists every rig linked, box key
given and CLI signed in through a link, plus rigs linked into an organization
you run. Each entry says how to undo it if it wasn't you.
