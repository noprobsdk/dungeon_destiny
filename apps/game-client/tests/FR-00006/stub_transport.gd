# FR-00006: a stand-in for the HTTP transport that also takes the method and
# body of a POST. It never touches the network: it records each call and
# answers with the queued responses.
extends RefCounted

var calls: Array[Dictionary] = []
var responses: Array[Dictionary] = []


func queue_response(http_status: int, body: Variant) -> void:
	var text: String = body if body is String else JSON.stringify(body)
	responses.append({"ok": true, "http_status": http_status, "body": text, "error": ""})


func queue_network_error(error: String = "timeout") -> void:
	responses.append({"ok": false, "http_status": 0, "body": "", "error": error})


func send(url: String, headers: PackedStringArray, method: int = HTTPClient.METHOD_GET, body: String = "") -> Dictionary:
	calls.append({"url": url, "headers": headers, "method": method, "body": body})
	if responses.is_empty():
		return {"ok": false, "http_status": 0, "body": "", "error": "no stubbed response"}
	return responses.pop_front()


func paths() -> Array[String]:
	var result: Array[String] = []
	for call in calls:
		result.append(String(call.url).trim_prefix("https://gateway.example.test"))
	return result


func header(call_index: int, name: String) -> String:
	for line: String in calls[call_index].headers:
		if line.to_lower().begins_with(name.to_lower() + ":"):
			return line.substr(name.length() + 1).strip_edges()
	return ""
