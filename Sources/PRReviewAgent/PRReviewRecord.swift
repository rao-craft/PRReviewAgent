//  WHAT: The agent's record in Granite's roster section, so an app that links the package finds `prreview` unlisted.

import GraniteAgents

/// The PRReview agent's place in Granite's roster: an app that links this package finds the `prreview` agent by this
/// record, with nothing listed by hand.
@used @section("__DATA_CONST,__granite")
let prReviewRecord: GraniteRoster.Record = { GraniteRoster.record(PRReviewAgent.self) }
