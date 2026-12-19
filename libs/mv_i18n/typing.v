module mv_i18n

pub type TranslationLanguage = map[string]TranslationCategory

pub type TranslationCategory = map[string]TranslationData

pub type TranslationData = map[string]string
