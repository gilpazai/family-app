CREATE TABLE event_drafts (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    raw_text    TEXT NOT NULL,
    parsed_data JSONB NOT NULL,
    status      VARCHAR(20) NOT NULL DEFAULT 'draft'
                    CHECK (status IN ('draft', 'approved', 'rejected')),
    created_by  UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX event_drafts_status_idx ON event_drafts(status);
CREATE INDEX event_drafts_created_by_idx ON event_drafts(created_by);
