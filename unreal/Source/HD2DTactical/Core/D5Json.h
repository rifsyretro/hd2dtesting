#pragma once

#include <cstdint>
#include <map>
#include <string>
#include <vector>

namespace hd2d {

enum class JsonType { Null, Bool, Number, String, Array, Object };

struct JsonValue {
	JsonType type = JsonType::Null;
	bool b = false;
	double n = 0.0;
	std::string s;
	std::vector<JsonValue> a;
	std::map<std::string, JsonValue> o;

	bool is_null() const { return type == JsonType::Null; }
	bool is_bool() const { return type == JsonType::Bool; }
	bool is_number() const { return type == JsonType::Number; }
	bool is_string() const { return type == JsonType::String; }
	bool is_array() const { return type == JsonType::Array; }
	bool is_object() const { return type == JsonType::Object; }

	bool as_bool(bool fallback = false) const { return is_bool() ? b : fallback; }
	double as_number(double fallback = 0.0) const { return is_number() ? n : fallback; }
	int as_int(int fallback = 0) const { return is_number() ? static_cast<int>(n) : fallback; }
	const std::string& as_string() const {
		static const std::string kEmpty;
		return is_string() ? s : kEmpty;
	}

	const JsonValue* get(const std::string& key) const {
		if (!is_object()) {
			return nullptr;
		}
		auto it = o.find(key);
		return it == o.end() ? nullptr : &it->second;
	}

	const JsonValue& at(const std::string& key) const {
		static const JsonValue kNull;
		const JsonValue* v = get(key);
		return v ? *v : kNull;
	}

	bool has(const std::string& key) const { return get(key) != nullptr; }
};

class JsonParser {
public:
	static bool parse(const std::string& text, JsonValue& out, std::string& error);
	static bool parse_file(const std::string& path, JsonValue& out, std::string& error);
	static std::string read_file(const std::string& path, std::string& error);
};

int json_int(const JsonValue& obj, const std::string& key, int fallback = 0);
bool json_bool(const JsonValue& obj, const std::string& key, bool fallback = false);
std::string json_string(const JsonValue& obj, const std::string& key, const std::string& fallback = {});
bool json_is_null_or_missing(const JsonValue& obj, const std::string& key);

}  // namespace hd2d
