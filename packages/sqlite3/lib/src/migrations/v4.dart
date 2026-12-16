// Tag values are matched byte for byte since #812, so the folded values the
// previous schema wrote are rebuilt from the events' own tags. The CASE and
// json_type guards keep a corrupt tags column from aborting the upgrade.
const v4 = r'''
DELETE FROM event_tags;
INSERT INTO event_tags (event_id, name, value)
SELECT e.id,
       json_extract(t.value, '$[0]'),
       CASE WHEN json_array_length(t.value) > 1
            THEN json_extract(t.value, '$[1]') END
FROM events e,
     json_each(CASE WHEN json_valid(e.tags) THEN e.tags ELSE '[]' END) t
WHERE json_type(t.value) = 'array'
  AND json_array_length(t.value) > 0
  AND json_extract(t.value, '$[0]') IS NOT NULL;
''';
