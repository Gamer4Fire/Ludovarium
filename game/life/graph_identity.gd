@tool
extends RefCounted

# Topic equality is significant. The editor coordinates and actual spelling are not.
static func digest(graph,keys):
	var copy=graph.duplicate(true)
	copy.erase("title")
	for q in copy.get("quests",[]):q.erase("title")
	var topics={}
	for row in copy.nodes:
		var topic=row.title.strip_edges().to_lower()
		for key in ["body","title","x","y"]:row.erase(key)
		if row.kind>=4:
			if not topics.has(topic):topics[topic]=topics.size()
			row.topic=topics[topic]
	return JSON.stringify(["story-rules-v2",copy,keys]).sha256_text()
