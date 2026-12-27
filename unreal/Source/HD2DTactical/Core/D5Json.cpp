#include "D5Json.h"

#include <cctype>
#include <cstdlib>
#include <fstream>
#include <sstream>

namespace hd2d {
namespace {

class Parser {
public:
	explicit Parser(const std::string& text) : text_(text) {}

	bool parse_value(JsonValue& out) {
		skip_ws();
		if (i_ >= text_.size()) {
			return fail("unexpected end of input");
		}
		const char c = text_[i_];
		if (c == '{') {
			return parse_object(out);
		}
		if (c == '[') {
			return parse_array(out);
		}
		if (c == '"') {
			out.type = JsonType::String;
			return parse_string(out.s);
		}
		if (c == 't' || c == 'f') {
			return parse_bool(out);
		}
		if (c == 'n') {
			return parse_null(out);
		}
		if (c == '-' || std::isdigit(static_cast<unsigned char>(c))) {
			return parse_number(out);
		}
		return fail(std::string("unexpected character '") + c + "'");
	}

	bool at_end() {
		skip_ws();
		return i_ >= text_.size();
	}

	const std::string& error() const { return error_; }

private:
	const std::string& text_;
	size_t i_ = 0;
	std::string error_;

	bool fail(const std::string& msg) {
		if (error_.empty()) {
			error_ = msg + " at offset " + std::to_string(i_);
		}
		return false;
	}

	void skip_ws() {
		while (i_ < text_.size() && std::isspace(static_cast<unsigned char>(text_[i_]))) {
			++i_;
		}
	}

	bool parse_object(JsonValue& out) {
		out = JsonValue{};
		out.type = JsonType::Object;
		++i_;  // {
		skip_ws();
		if (i_ < text_.size() && text_[i_] == '}') {
			++i_;
			return true;
		}
		while (i_ < text_.size()) {
			skip_ws();
			if (i_ >= text_.size() || text_[i_] != '"') {
				return fail("expected object key");
			}
			std::string key;
			if (!parse_string(key)) {
				return false;
			}
			skip_ws();
			if (i_ >= text_.size() || text_[i_] != ':') {
				return fail("expected ':'");
			}
			++i_;
			JsonValue value;
			if (!parse_value(value)) {
				return false;
			}
			out.o.emplace(std::move(key), std::move(value));
			skip_ws();
			if (i_ < text_.size() && text_[i_] == ',') {
				++i_;
				continue;
			}
			if (i_ < text_.size() && text_[i_] == '}') {
				++i_;
				return true;
			}
			return fail("expected ',' or '}'");
		}
		return fail("unterminated object");
	}

	bool parse_array(JsonValue& out) {
		out = JsonValue{};
		out.type = JsonType::Array;
		++i_;  // [
		skip_ws();
		if (i_ < text_.size() && text_[i_] == ']') {
			++i_;
			return true;
		}
		while (i_ < text_.size()) {
			JsonValue value;
			if (!parse_value(value)) {
				return false;
			}
			out.a.push_back(std::move(value));
			skip_ws();
			if (i_ < text_.size() && text_[i_] == ',') {
				++i_;
				continue;
			}
			if (i_ < text_.size() && text_[i_] == ']') {
				++i_;
				return true;
			}
			return fail("expected ',' or ']'");
		}
		return fail("unterminated array");
	}

	bool parse_string(std::string& out) {
		if (text_[i_] != '"') {
			return fail("expected string");
		}
		++i_;
		out.clear();
		while (i_ < text_.size()) {
			const char c = text_[i_++];
			if (c == '"') {
				return true;
			}
			if (c == '\\') {
				if (i_ >= text_.size()) {
					return fail("unterminated escape");
				}
				const char e = text_[i_++];
				switch (e) {
					case '"':
					case '\\':
					case '/':
						out.push_back(e);
						break;
					case 'b':
						out.push_back('\b');
						break;
					case 'f':
						out.push_back('\f');
						break;
					case 'n':
						out.push_back('\n');
						break;
					case 'r':
						out.push_back('\r');
						break;
					case 't':
						out.push_back('\t');
						break;
					case 'u': {
						if (i_ + 4 > text_.size()) {
							return fail("bad unicode escape");
						}
						unsigned code = 0;
						for (int k = 0; k < 4; ++k) {
							const char h = text_[i_++];
							code <<= 4;
							if (h >= '0' && h <= '9') {
								code |= static_cast<unsigned>(h - '0');
							} else if (h >= 'a' && h <= 'f') {
								code |= static_cast<unsigned>(h - 'a' + 10);
							} else if (h >= 'A' && h <= 'F') {
								code |= static_cast<unsigned>(h - 'A' + 10);
							} else {
								return fail("bad unicode hex");
							}
						}
						if (code < 0x80) {
							out.push_back(static_cast<char>(code));
						} else if (code < 0x800) {
							out.push_back(static_cast<char>(0xC0 | (code >> 6)));
							out.push_back(static_cast<char>(0x80 | (code & 0x3F)));
						} else {
							out.push_back(static_cast<char>(0xE0 | (code >> 12)));
							out.push_back(static_cast<char>(0x80 | ((code >> 6) & 0x3F)));
							out.push_back(static_cast<char>(0x80 | (code & 0x3F)));
						}
						break;
					}
					default:
						return fail("bad escape");
				}
			} else {
				out.push_back(c);
			}
		}
		return fail("unterminated string");
	}

	bool parse_bool(JsonValue& out) {
		if (text_.compare(i_, 4, "true") == 0) {
			i_ += 4;
			out = JsonValue{};
			out.type = JsonType::Bool;
			out.b = true;
			return true;
		}
		if (text_.compare(i_, 5, "false") == 0) {
			i_ += 5;
			out = JsonValue{};
			out.type = JsonType::Bool;
			out.b = false;
			return true;
		}
		return fail("invalid boolean");
	}

	bool parse_null(JsonValue& out) {
		if (text_.compare(i_, 4, "null") == 0) {
			i_ += 4;
			out = JsonValue{};
			out.type = JsonType::Null;
			return true;
		}
		return fail("invalid null");
	}

	bool parse_number(JsonValue& out) {
		const size_t start = i_;
		if (text_[i_] == '-') {
			++i_;
		}
		if (i_ >= text_.size() || !std::isdigit(static_cast<unsigned char>(text_[i_]))) {
			return fail("invalid number");
		}
		if (text_[i_] == '0') {
			++i_;
		} else {
			while (i_ < text_.size() && std::isdigit(static_cast<unsigned char>(text_[i_]))) {
				++i_;
			}
		}
		if (i_ < text_.size() && text_[i_] == '.') {
			++i_;
			if (i_ >= text_.size() || !std::isdigit(static_cast<unsigned char>(text_[i_]))) {
				return fail("invalid fraction");
			}
			while (i_ < text_.size() && std::isdigit(static_cast<unsigned char>(text_[i_]))) {
				++i_;
			}
		}
		if (i_ < text_.size() && (text_[i_] == 'e' || text_[i_] == 'E')) {
			++i_;
			if (i_ < text_.size() && (text_[i_] == '+' || text_[i_] == '-')) {
				++i_;
			}
			if (i_ >= text_.size() || !std::isdigit(static_cast<unsigned char>(text_[i_]))) {
				return fail("invalid exponent");
			}
			while (i_ < text_.size() && std::isdigit(static_cast<unsigned char>(text_[i_]))) {
				++i_;
			}
		}
		out = JsonValue{};
		out.type = JsonType::Number;
		out.n = std::strtod(text_.c_str() + start, nullptr);
		return true;
	}
};

}  // namespace

bool JsonParser::parse(const std::string& text, JsonValue& out, std::string& error) {
	Parser p(text);
	if (!p.parse_value(out)) {
		error = p.error();
		return false;
	}
	if (!p.at_end()) {
		error = "trailing data after JSON value";
		return false;
	}
	error.clear();
	return true;
}

std::string JsonParser::read_file(const std::string& path, std::string& error) {
	std::ifstream in(path, std::ios::binary);
	if (!in) {
		error = "failed to open " + path;
		return {};
	}
	std::ostringstream ss;
	ss << in.rdbuf();
	error.clear();
	return ss.str();
}

bool JsonParser::parse_file(const std::string& path, JsonValue& out, std::string& error) {
	const std::string text = read_file(path, error);
	if (!error.empty()) {
		return false;
	}
	return parse(text, out, error);
}

int json_int(const JsonValue& obj, const std::string& key, int fallback) {
	const JsonValue* v = obj.get(key);
	if (!v || v->is_null()) {
		return fallback;
	}
	return v->as_int(fallback);
}

bool json_bool(const JsonValue& obj, const std::string& key, bool fallback) {
	const JsonValue* v = obj.get(key);
	if (!v || v->is_null()) {
		return fallback;
	}
	return v->as_bool(fallback);
}

std::string json_string(const JsonValue& obj, const std::string& key, const std::string& fallback) {
	const JsonValue* v = obj.get(key);
	if (!v || !v->is_string()) {
		return fallback;
	}
	return v->s;
}

bool json_is_null_or_missing(const JsonValue& obj, const std::string& key) {
	const JsonValue* v = obj.get(key);
	return v == nullptr || v->is_null();
}

}  // namespace hd2d
