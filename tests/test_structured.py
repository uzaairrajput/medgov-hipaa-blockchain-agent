"""Structured (no-LLM) answers and vague-pain handling, as required by the reviewer."""
import pytest

from medgov.agent.orchestrator import GovernedAgent
from medgov.config import Settings
from medgov.ml import data, ensemble
from medgov.nlp.symptoms import LexiconExtractor, find_ambiguous
from medgov.security.store import User

P = User("p", "patient")


@pytest.fixture(scope="module")
def agent(tmp_path_factory):
    s = Settings(data_dir=tmp_path_factory.mktemp("structured"))
    s.response_mode = "structured"
    a = GovernedAgent(s, use_llm=False)
    b, m = ensemble.train(*data.synthetic_dataset(n=2000), "t")
    ensemble.save(b, s.model_path)
    a.register_model(m)
    a.store.create_user("p", "patient")
    a.set_consent(P, True)
    return a


def test_vague_pain_still_gets_a_diagnosis(agent):
    r = agent.ask(P, "I have pain")
    assert r["decision"] == "allowed"
    assert r["differential"]["term"] == "pain" and "Chest Pain" in r["differential"]["candidates"]
    assert len(r["prediction"]["top"]) >= 1
    assert r["related_symptoms"] and "Possible diagnosis" in r["message"]
    assert r["engines"]["llm"] == "structured (no LLM)"


def test_specific_pain_is_not_ambiguous(agent):
    r = agent.ask(P, "I have chest pain")
    assert r["differential"] is None and "Chest Pain" in r["symptoms"]


def test_negated_pain_is_ignored():
    assert find_ambiguous("no pain, just a fever", ["fever"]) == ()
    assert LexiconExtractor().extract("I have an ache").ambiguous[0]["term"] == "ache"


def test_structured_reply_lists_related_symptoms(agent):
    r = agent.ask(P, "fever and cough")
    assert r["prediction"]["top"][0]["condition"] == "Respiratory infection"
    assert any("Sore Throat" in x["symptoms"] for x in r["related_symptoms"])
    assert "Model votes" in r["message"]
