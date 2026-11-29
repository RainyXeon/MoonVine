module context

pub type TranslationLanguage = map[string]TranslationCategory

pub type TranslationCategory = map[string]TranslationData

pub type TranslationData = map[string]string
