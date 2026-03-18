# LLM Structured Output Research

Reference for implementing `parseMessage()` using native `fetch()` in Node.js.
All three providers can return a guaranteed-valid JSON object when configured correctly.

---

## 1. OpenAI — `response_format` with `json_schema`

**Endpoint:** `POST https://api.openai.com/v1/chat/completions`

### Request body

```json
{
  "model": "gpt-4o-2024-08-06",
  "messages": [
    {
      "role": "system",
      "content": "Extract the event details from the user message."
    },
    {
      "role": "user",
      "content": "Remind me to pick up Maya from school tomorrow at 3pm"
    }
  ],
  "response_format": {
    "type": "json_schema",
    "json_schema": {
      "name": "parsed_event",
      "strict": true,
      "schema": {
        "type": "object",
        "properties": {
          "title":       { "type": "string" },
          "date":        { "type": "string", "description": "ISO 8601 date" },
          "time":        { "type": "string", "description": "HH:MM 24-hour" },
          "participants":{ "type": "array", "items": { "type": "string" } }
        },
        "required": ["title", "date", "time", "participants"],
        "additionalProperties": false
      }
    }
  }
}
```

**Required fields inside `json_schema`:**

| Field    | Type    | Notes |
|----------|---------|-------|
| `name`   | string  | Arbitrary identifier; appears in the response |
| `strict` | boolean | Must be `true` to guarantee schema compliance |
| `schema` | object  | Standard JSON Schema draft; all properties must be in `required` when `strict: true`; `additionalProperties` must be `false` |

### Minimal response structure

```json
{
  "id": "chatcmpl-...",
  "choices": [
    {
      "index": 0,
      "message": {
        "role": "assistant",
        "content": "{\"title\":\"Pick up Maya\",\"date\":\"2026-03-18\",\"time\":\"15:00\",\"participants\":[\"Maya\"]}",
        "refusal": null
      },
      "finish_reason": "stop"
    }
  ]
}
```

**Parsed output location:** `choices[0].message.content` — a JSON string; call `JSON.parse()` on it.

### Node.js extraction

```js
const raw = response.choices[0].message.content;
const parsed = JSON.parse(raw); // { title, date, time, participants }
```

### Notes

- `strict: true` causes the model to refuse ambiguous completions rather than hallucinate keys.
- `finish_reason` will be `"stop"` on success; check for `"content_filter"` or `"length"` as error signals.
- Model must support Structured Outputs (gpt-4o-mini-2024-07-18 or newer; not available on gpt-3.5-turbo).
- If the model cannot satisfy the schema it sets `message.refusal` to a non-null string and `content` to null.

---

## 2. Anthropic — Tool use with `tool_choice`

**Endpoint:** `POST https://api.anthropic.com/v1/messages`

Anthropic does not have a `response_format` field. The canonical pattern for structured output is to define a tool whose `input_schema` is the target JSON shape, then force the model to call that tool via `tool_choice`.

### Request body

```json
{
  "model": "claude-opus-4-6",
  "max_tokens": 1024,
  "tools": [
    {
      "name": "parsed_event",
      "description": "Extract structured event data from the user message.",
      "input_schema": {
        "type": "object",
        "properties": {
          "title":        { "type": "string" },
          "date":         { "type": "string", "description": "ISO 8601 date" },
          "time":         { "type": "string", "description": "HH:MM 24-hour" },
          "participants": { "type": "array", "items": { "type": "string" } }
        },
        "required": ["title", "date", "time", "participants"]
      }
    }
  ],
  "tool_choice": {
    "type": "tool",
    "name": "parsed_event"
  },
  "messages": [
    {
      "role": "user",
      "content": "Remind me to pick up Maya from school tomorrow at 3pm"
    }
  ]
}
```

**Key fields:**

| Field | Notes |
|-------|-------|
| `tools[].name` | Must match `tool_choice.name` exactly |
| `tools[].input_schema` | Standard JSON Schema object; Anthropic validates the model output against this |
| `tool_choice.type` | `"tool"` forces exactly this tool; `"auto"` lets the model decide |
| `tool_choice.name` | Name of the tool to force |

### Minimal response structure

```json
{
  "id": "msg_...",
  "type": "message",
  "role": "assistant",
  "content": [
    {
      "type": "tool_use",
      "id": "toolu_...",
      "name": "parsed_event",
      "input": {
        "title": "Pick up Maya",
        "date": "2026-03-18",
        "time": "15:00",
        "participants": ["Maya"]
      }
    }
  ],
  "stop_reason": "tool_use",
  "usage": { "input_tokens": 312, "output_tokens": 48 }
}
```

**Parsed output location:** `content[0].input` — already a parsed JavaScript object; no `JSON.parse()` needed.

### Node.js extraction

```js
const toolBlock = response.content.find(b => b.type === 'tool_use' && b.name === 'parsed_event');
const parsed = toolBlock.input; // { title, date, time, participants }
```

### Notes

- `stop_reason` will be `"tool_use"` on success. Any other value means the tool was not called.
- The `content` array may contain multiple blocks if the model generates text before tool use; always filter by `type === 'tool_use'`.
- Required headers: `x-api-key: <key>`, `anthropic-version: 2023-06-01`, `content-type: application/json`.
- `input` is a native object — Anthropic deserializes it server-side before returning the response.

---

## 3. Google Gemini — `generationConfig` with `response_schema`

**Endpoint:** `POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={API_KEY}`

Example model: `gemini-1.5-pro-latest`

### Request body

```json
{
  "contents": [
    {
      "role": "user",
      "parts": [
        {
          "text": "Extract the event details.\n\nMessage: Remind me to pick up Maya from school tomorrow at 3pm"
        }
      ]
    }
  ],
  "generationConfig": {
    "response_mime_type": "application/json",
    "response_schema": {
      "type": "OBJECT",
      "properties": {
        "title":        { "type": "STRING" },
        "date":         { "type": "STRING", "description": "ISO 8601 date" },
        "time":         { "type": "STRING", "description": "HH:MM 24-hour" },
        "participants": {
          "type": "ARRAY",
          "items": { "type": "STRING" }
        }
      },
      "required": ["title", "date", "time", "participants"]
    }
  }
}
```

**Key fields inside `generationConfig`:**

| Field | Notes |
|-------|-------|
| `response_mime_type` | Must be `"application/json"` to enable schema mode |
| `response_schema` | Gemini uses uppercase type names (`STRING`, `OBJECT`, `ARRAY`, `NUMBER`, `BOOLEAN`, `INTEGER`) not lowercase JSON Schema |

**Schema type mapping (Gemini vs JSON Schema):**

| JSON Schema | Gemini |
|-------------|--------|
| `"string"`  | `"STRING"` |
| `"object"`  | `"OBJECT"` |
| `"array"`   | `"ARRAY"` |
| `"number"`  | `"NUMBER"` |
| `"integer"` | `"INTEGER"` |
| `"boolean"` | `"BOOLEAN"` |

### Minimal response structure

```json
{
  "candidates": [
    {
      "content": {
        "parts": [
          {
            "text": "{\"title\":\"Pick up Maya\",\"date\":\"2026-03-18\",\"time\":\"15:00\",\"participants\":[\"Maya\"]}"
          }
        ],
        "role": "model"
      },
      "finishReason": "STOP",
      "index": 0
    }
  ],
  "usageMetadata": {
    "promptTokenCount": 42,
    "candidatesTokenCount": 38
  }
}
```

**Parsed output location:** `candidates[0].content.parts[0].text` — a JSON string; call `JSON.parse()` on it.

### Node.js extraction

```js
const raw = response.candidates[0].content.parts[0].text;
const parsed = JSON.parse(raw); // { title, date, time, participants }
```

### Notes

- The API key goes in the query string (`?key=...`), not the `Authorization` header.
- `finishReason` should be `"STOP"` on success; `"MAX_TOKENS"` or `"SAFETY"` indicate failure.
- System instructions use a separate top-level `"systemInstruction"` field, not a message with `role: "system"`:
  ```json
  {
    "systemInstruction": {
      "parts": [{ "text": "You are an NLP parser for family scheduling." }]
    },
    "contents": [ ... ],
    "generationConfig": { ... }
  }
  ```
- `response_schema` is supported in v1beta and v1; prefer v1beta for the latest features.

---

## Implementation Skeleton for `parseMessage()`

```js
// backend/modules/nlp/providers.js

const SYSTEM_PROMPT = 'Extract structured event data. Output only the JSON fields.';

const EVENT_SCHEMA_PROPERTIES = {
  title:        { type: 'string' },
  date:         { type: 'string' },
  time:         { type: 'string' },
  participants: { type: 'array', items: { type: 'string' } },
  isRecurring:  { type: 'boolean' },
};
const EVENT_SCHEMA_REQUIRED = ['title', 'date', 'time', 'participants', 'isRecurring'];

// --- OpenAI ---
async function parseWithOpenAI(text) {
  const res = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${process.env.OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o-2024-08-06',
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        { role: 'user',   content: text },
      ],
      response_format: {
        type: 'json_schema',
        json_schema: {
          name: 'parsed_event',
          strict: true,
          schema: {
            type: 'object',
            properties: EVENT_SCHEMA_PROPERTIES,
            required: EVENT_SCHEMA_REQUIRED,
            additionalProperties: false,
          },
        },
      },
    }),
  });
  const data = await res.json();
  if (data.choices[0].message.refusal) throw new Error('Model refused to parse');
  return JSON.parse(data.choices[0].message.content);
}

// --- Anthropic ---
async function parseWithAnthropic(text) {
  const res = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': process.env.ANTHROPIC_API_KEY,
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify({
      model: 'claude-opus-4-6',
      max_tokens: 1024,
      tools: [{
        name: 'parsed_event',
        description: SYSTEM_PROMPT,
        input_schema: {
          type: 'object',
          properties: EVENT_SCHEMA_PROPERTIES,
          required: EVENT_SCHEMA_REQUIRED,
        },
      }],
      tool_choice: { type: 'tool', name: 'parsed_event' },
      messages: [{ role: 'user', content: text }],
    }),
  });
  const data = await res.json();
  if (data.stop_reason !== 'tool_use') throw new Error('Tool was not called');
  const block = data.content.find(b => b.type === 'tool_use' && b.name === 'parsed_event');
  return block.input; // already an object
}

// --- Gemini ---
async function parseWithGemini(text) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-pro-latest:generateContent?key=${process.env.GEMINI_API_KEY}`;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents: [{ role: 'user', parts: [{ text }] }],
      generationConfig: {
        response_mime_type: 'application/json',
        response_schema: {
          type: 'OBJECT',
          properties: {
            title:        { type: 'STRING' },
            date:         { type: 'STRING' },
            time:         { type: 'STRING' },
            participants: { type: 'ARRAY', items: { type: 'STRING' } },
            isRecurring:  { type: 'BOOLEAN' },
          },
          required: EVENT_SCHEMA_REQUIRED,
        },
      },
    }),
  });
  const data = await res.json();
  if (data.candidates[0].finishReason !== 'STOP') throw new Error('Generation did not complete');
  return JSON.parse(data.candidates[0].content.parts[0].text);
}

module.exports = { parseWithOpenAI, parseWithAnthropic, parseWithGemini };
```

---

## Quick-Reference Summary

| Provider  | Key request field | Output location | Needs `JSON.parse()`? |
|-----------|------------------|-----------------|-----------------------|
| OpenAI    | `response_format.json_schema` | `choices[0].message.content` | Yes |
| Anthropic | `tools[].input_schema` + `tool_choice` | `content[0].input` | No |
| Gemini    | `generationConfig.response_schema` | `candidates[0].content.parts[0].text` | Yes |
