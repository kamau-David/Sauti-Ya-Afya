"""Fixed symptom vocabulary.

The cluster alert counts similar reports, so "diarrhea", "diarrhoea" and "watery
stool" must all be stored as the same word. Gemini is told to pick from SYMPTOMS, and
normalize_symptoms() cleans up whatever comes back, so the database only ever contains
words from this list.
"""

SYMPTOMS = (
    "fever",
    "chills",
    "vomiting",
    "nausea",
    "diarrhea",
    "bloody stool",
    "abdominal pain",
    "cough",
    "difficulty breathing",
    "sore throat",
    "runny nose",
    "chest pain",
    "headache",
    "body aches",
    "joint pain",
    "fatigue",
    "loss of appetite",
    "dizziness",
    "rash",
    "itching",
    "eye redness",
    "jaundice",
    "neck stiffness",
    "convulsions",
    "dehydration",
    "bleeding",
    "swelling",
    "wound or injury",
    "snake bite",
    "pregnancy complication",
    "other",
)

_SYMPTOM_SET = frozenset(SYMPTOMS)

# Other spellings or phrasings that should map to a word in SYMPTOMS.
SYNONYMS = {
    "diarrhoea": "diarrhea",
    "watery diarrhea": "diarrhea",
    "watery diarrhoea": "diarrhea",
    "loose stool": "diarrhea",
    "loose stools": "diarrhea",
    "bloody diarrhea": "bloody stool",
    "bloody diarrhoea": "bloody stool",
    "blood in stool": "bloody stool",
    "high fever": "fever",
    "high temperature": "fever",
    "temperature": "fever",
    "vomit": "vomiting",
    "throwing up": "vomiting",
    "stomach pain": "abdominal pain",
    "stomach ache": "abdominal pain",
    "belly pain": "abdominal pain",
    "abdominal cramps": "abdominal pain",
    "shortness of breath": "difficulty breathing",
    "trouble breathing": "difficulty breathing",
    "breathing difficulty": "difficulty breathing",
    "head ache": "headache",
    "muscle pain": "body aches",
    "body pain": "body aches",
    "body ache": "body aches",
    "tiredness": "fatigue",
    "weakness": "fatigue",
    "no appetite": "loss of appetite",
    "not eating": "loss of appetite",
    "dizzy": "dizziness",
    "convulsion": "convulsions",
    "seizure": "convulsions",
    "seizures": "convulsions",
    "fits": "convulsions",
    "snakebite": "snake bite",
    "injury": "wound or injury",
    "wound": "wound or injury",
    "rashes": "rash",
    "itchy skin": "itching",
    "itch": "itching",
    "red eyes": "eye redness",
    "yellow eyes": "jaundice",
    "stiff neck": "neck stiffness",
}


def _clean(term) -> str:
    text = str(term).strip().lower().replace("_", " ").replace("-", " ")
    return " ".join(text.split())


def normalize_symptoms(raw, limit: int = 8) -> list:
    """Map whatever the AI returned onto the fixed vocabulary.

    Synonyms are mapped, anything unknown becomes "other", duplicates are removed and
    the order is kept.
    """
    result = []
    for term in raw or []:
        word = _clean(term)
        if not word:
            continue
        word = SYNONYMS.get(word, word)
        if word not in _SYMPTOM_SET:
            word = "other"
        if word not in result:
            result.append(word)
    return result[:limit]