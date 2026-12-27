//! Under which names the page's files lie on the server.

use base::Json;

/// **Every file but `index.html` lies under a name that carries what is in it**, `sheets/ground.1f3a….webp`, and `index.html`
/// says which. A browser keeps what it fetched for ten minutes without asking again, each file for itself, so under
/// names that stay the same a new build's table would be laid beside an old build's pictures. The game asks by the plain
/// name and knows nothing of this. Written by `tools/page-files.py`; a page that says nothing has its files under their plain
/// names.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Names(Vec<(String, String)>);

impl Names {
    /// Reads the record of `index.html`: under each file's plain name the one it lies under.
    pub(crate) fn read(text: &str) -> Self {
        let record = Json::parse(text).ok();
        let pairs = record.as_ref().and_then(Json::as_record);
        let pairs = pairs.into_iter().flat_map(|record| record.iter());
        let named =
            pairs.filter_map(|(plain, lies)| Some((plain.clone(), lies.as_str()?.to_owned())));
        Self(named.collect())
    }

    /// Where the file `plain` lies.
    pub(crate) fn of<'a>(&'a self, plain: &'a str) -> &'a str {
        let found = self.0.iter().find(|(name, _)| name == plain);
        found.map_or(plain, |(_, lies)| lies)
    }
}

#[cfg(test)]
mod tests;
