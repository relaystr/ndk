### Gossip/outbox model of relay discovery and connectivity

The simplest characterization of the gossip model is just this: _reading the posts of people you follow from the relays that they wrote them to._

<img src="https://mikedilger.com/gossip-model/gossip-model.png" style="width:400px; height:400px"/>

That is only half of it. Everybody declares two kinds of relays in their relay list
([NIP-65](https://github.com/nostr-protocol/nips/blob/master/65.md)):

| | Marked as | Used for |
| --- | --- | --- |
| Outbox | `write` | where someone publishes. Read their posts there |
| Inbox | `read` | where someone looks for events that mention them. Send replies and reactions there |

A reply therefore goes to your own outboxes, where your followers look, and to the
inboxes of the people you reply to, who may not follow you. This also makes the
replies to a post easy to find: look in the inboxes of its author.

A relay without a marker is both. The model is for public events only, direct
messages have [their own inbox list](/usecases/dms.md).

To use it, see [enabling gossip](/guides/enabling-gossip.md).

more details on <https://mikedilger.com/gossip-model/>
