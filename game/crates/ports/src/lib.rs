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
//! **Who makes a thing.** The root makes each part once and hands it what it keeps. What a part needs several of while the
//! game runs, or anew for a day, it asks a maker for that the root hands in, and holds it in a box behind its trait:
//!
//! | Maker | Makes | Held and stepped by |
//! |---|---|---|
//! | [`MakesEvents`] | a [`LiveEvent`], of a core and its [`Ability`]s | the event manager |
//! | [`MakesBodies`] | a [`CrowdBody`], of a body and what makes it a walker or a car | the crowd's keeper |
//! | [`MakesTheRules`], [`MakesTheDraw`], [`MakesBags`] | the judging and the drawing of a day | the root, who lends them |
//!
//! The order in which all of it happens is [`CITY_STEP`]; what of it is compared with the old game is
//! [`fingerprint`].

mod abilities;
mod answers;
mod around;
mod carried;
mod checks;
mod crowd;
mod dawn;
pub mod fingerprint;
mod going_on;
mod her;
mod ids;
mod in_view;
mod input;
mod lanes;
mod live_event;
mod live_events;
mod making;
mod modelled_figure;
mod order;
mod placing;
mod sent;
mod shared;
mod solid;
mod told;
mod van_crew;
mod warnings;
mod ways;

pub use abilities::*;
pub use answers::Answers;
pub use around::*;
pub use carried::*;
pub use checks::*;
pub use crowd::*;
pub use dawn::*;
pub use going_on::*;
pub use her::*;
pub use ids::*;
pub use in_view::*;
pub use input::*;
pub use lanes::*;
pub use live_event::*;
pub use live_events::*;
pub use making::*;
pub use modelled_figure::*;
pub use order::*;
pub use placing::*;
pub use sent::*;
pub use shared::*;
pub use solid::*;
pub use told::*;
pub use van_crew::*;
pub use warnings::*;
pub use ways::*;
