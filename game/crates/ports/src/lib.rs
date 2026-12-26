//! What is asked while the game runs, each as a trait with a fake, and what is told to her.
//!
//! **Which of the three a thing is.** A result that no step changes is a value in `facts` and not here. What one part
//! asks another while the game runs is a trait here, with a fake that works beside it. What a part tells others is a
//! list here ([`HerOrder`], [`Told`], [`FrontOrder`]).
//!
//! **The seven seams** where the old game's answers are recorded and given to the new one, looked up by the step and the
//! question ([`Answers`]):
//!
//! | Seam | Traits |
//! |---|---|
//! | the live events | [`LiveEvents`] |
//! | the way-finder | [`WayFinder`], [`ChaseWays`], [`WhereToStart`] |
//! | the crowd's seams | [`PassersBy`], [`HutLines`], [`CarsMakeWay`] |
//! | what is in view | [`InView`] |
//! | the generator's checks | [`CityChecks`] |
//! | a place judged and taken | [`PlaceJudge`], [`PlaceBook`] |
//! | may it go on this way | [`MayGoOn`] |
//!
//! **Nothing here outlives a call.** Who has to find a thing again keeps its number ([`facts::EventId`] and its like); what a
//! step is lent ([`AroundHer`], [`AroundAnEvent`], [`Streets`]) is put together by the root out of separate fields and
//! is gone when the call returns.
//!
//! The order in which all of it happens is [`CITY_STEP`]; what of it is compared with the old game is
//! [`fingerprint`].

mod abilities;
mod answers;
mod around;
mod checks;
mod crowd;
mod dawn;
pub mod fingerprint;
mod going_on;
mod her;
mod ids;
mod in_view;
mod live_events;
mod order;
mod placing;
mod sent;
mod shared;
mod solid;
mod told;
mod warnings;
mod ways;

pub use abilities::*;
pub use answers::Answers;
pub use around::*;
pub use checks::*;
pub use crowd::*;
pub use dawn::*;
pub use going_on::*;
pub use her::*;
pub use ids::*;
pub use in_view::*;
pub use live_events::*;
pub use order::*;
pub use placing::*;
pub use sent::*;
pub use shared::*;
pub use solid::*;
pub use told::*;
pub use warnings::*;
pub use ways::*;
