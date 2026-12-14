# ADR 0004: Login with GitHub, for one account

Status: accepted on 2026-12-14. It changes the privacy rules and N1 of the [spec](../SPEC.md).

## Context

The app had one door: a password, good enough only behind an identity check such as Cloudflare Access. Whoever installs it
had to set up that check first. The owner wants to log in with GitHub and be able to do without the check, and expects
users, teams and permissions some day. Nobody is waiting for an invitation today.

## Decision

**1. An installation can turn on the login with GitHub,** by giving the two values of an OAuth app. Without them nothing
changes, and nobody needs an account anywhere to try the app.

**2. One door at a time.** With GitHub on, the password opens nothing. A forgotten password would otherwise be the weakest way
into an app that is now on the internet. The way back is on the server, not on the page. It holds
while an account is let in, so a start that forgets the two values locks everybody out instead of bringing the password
back.

**3. The first to finish the setup is the owner.** A new installation opens on a page that connects a GitHub account, or takes
a password when GitHub is off, as other self-hosted tools do. It opens only while there is no owner. After that, only a
command on the server lets another account in, so nobody can use the setup to keep an installation with data. The account is
kept by its number: one with the same email does not enter, and a name that changes hands opens nothing.

A first version asked for a code that only the server showed. The owner took it out: a new installation is empty, and
whoever has the server can start over if a stranger comes first.

**4. Accounts live in `identities`,** apart from `owners`. Google, or a second account, is one more row.

**5. The session says who acts.** The history keeps writing `owner`, and the domain keeps Accept and Reject for them.

OmniAuth does the exchange. It brings a dozen gems, and it is worth it: a mistake in that exchange opens the app, and it is
the same work for the next provider.

## Left out, and what it will need

- **Google.** Its gem, its two values and its button.
- **Inviting people.** No query looks at who is asking, so today whoever enters sees every space. Before the first
  invitation: `users` in place of `owners`, who belongs to each space, and a test with two people and two spaces for every
  screen, search and address. An invitation would be a link that works once, because the app sends no mail.
- **Teams and permissions.** To keep one person's work apart there are already spaces.
- **Naming other people in the history.** Events are never rewritten, so `owner` will always mean the first one, and anybody
  else needs a name that cannot be confused with it.

## Consequences

- N1 has its first exception: during a login the server asks GitHub who it is. The tests still refuse the network.
- Without a check in front, a defect in the app or in Rails can be reached from the internet. Updating stops being optional.
- If GitHub is down, nobody can log in. Sessions already open keep working.
- The [panel](../EXPERTS.md) was split on when. `elena` and `oskar` would have waited until after V1. `elena`
  said of resuming a story and getting the standup from the summary: "OAuth no mejora ninguna de esas dos cosas". The owner chose to have the login now and leave the rest out.

## Look again if

Somebody else needs to enter, with a name and a space to share.
