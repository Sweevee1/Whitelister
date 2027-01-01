import pytest
import requests

from whitelister import twitch_client
from whitelister.twitch_client import TwitchEventSubClient

REWARD = {"id": "r1", "title": "Fairy", "cost": 1}


class _Resp:
    def __init__(self, status, data=None):
        self.status_code = status
        self.ok = status < 400
        self.text = ""
        self._data = data or {}

    def json(self):
        return self._data

    def raise_for_status(self):
        if not self.ok:
            raise requests.HTTPError(str(self.status_code))


@pytest.fixture
def twitch(monkeypatch):
    """A client whose access token has expired, against a fake Twitch."""
    saved, calls = [], {"api": [], "renew": 0, "renew_ok": True}

    def request(method, url, headers, timeout, **kwargs):
        token = headers["Authorization"].removeprefix("Bearer ")
        calls["api"].append((method, url.removeprefix(twitch_client.HELIX), token))
        if token != "new":
            return _Resp(401)
        return _Resp(202) if method == "POST" else _Resp(200, {"data": [REWARD]})

    def post(url, data, timeout):
        assert url == twitch_client.TWITCH_TOKEN_URL
        calls["renew"] += 1
        if not calls["renew_ok"]:
            return _Resp(400)
        return _Resp(200, {"access_token": "new", "refresh_token": "refresh2"})

    monkeypatch.setattr(twitch_client.requests, "request", request)
    monkeypatch.setattr(twitch_client.requests, "post", post)
    client = TwitchEventSubClient(
        client_id="id", client_secret="secret", access_token="old", refresh_token="refresh1",
        broadcaster_id="42", rewards={}, on_redemption=lambda *a: None,
        on_token_refresh=lambda *tokens: saved.append(tokens))
    return client, calls, saved


def test_get_rewards_renews_an_expired_token(twitch):
    client, calls, saved = twitch
    assert client.get_rewards() == [{"id": "r1", "title": "Fairy"}]
    assert [token for _, _, token in calls["api"]] == ["old", "new"]
    assert saved == [("new", "refresh2")]
    client.get_rewards()
    assert calls["renew"] == 1


def test_get_rewards_raises_when_the_token_cannot_be_renewed(twitch):
    client, calls, saved = twitch
    calls["renew_ok"] = False
    with pytest.raises(requests.HTTPError):
        client.get_rewards()
    assert len(calls["api"]) == 1 and saved == []


def test_subscribe_still_renews_an_expired_token(twitch):
    client, calls, _ = twitch
    assert client._subscribe(None, "session") is True
    assert calls["renew"] == 1


def test_a_token_renewed_by_another_thread_is_not_renewed_again(twitch):
    client, calls, _ = twitch
    client._access_token = "new"
    assert client._refresh_tokens("old") is True
    assert calls["renew"] == 0
