-- Renders Safari's iCloud Tabs (CloudTabs.db) as one HTML page, grouped by device.
-- Run: sqlite3 CloudTabs.db ".output index.html" ".read tabs.sql"
SELECT '<!doctype html><meta charset=utf-8><meta http-equiv=refresh content=60><title>iCloud Tabs</title>
<style>
:root{color-scheme:light dark;--a:light-dark(#006699,#a1ddff)}
body{font:14px -apple-system,sans-serif;max-width:46rem;min-height:100vh;margin:0 auto;padding:2rem 1rem;box-sizing:border-box;display:flex;flex-direction:column;justify-content:center}
.nf{font-family:"ZedMono Nerd Font Mono";margin-right:.4rem;color:var(--a)}
li img{width:16px;height:16px;vertical-align:-3px;margin-right:.55rem;border-radius:3px}
h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;opacity:.6;margin:1.6rem 0 .4rem}
ul{list-style:none;padding:0;margin:0}li{padding:.25rem 0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
a{color:inherit;text-decoration:none}a:hover{color:var(--a)}small{opacity:.45;margin-left:.5rem}
</style>' || coalesce(group_concat(section, ''), '<p>No iCloud tabs.</p>')
FROM (
  SELECT '<h2><span class=nf>' || CASE WHEN d.device_name LIKE '%iPhone%' THEN '&#xF011C;' WHEN d.device_name LIKE '%iPad%' THEN '&#xF04F6;' WHEN d.device_name LIKE '%Book%' THEN '&#xF0322;' ELSE '&#xF0379;' END || '</span>' || replace(replace(replace(d.device_name,'&','&amp;'),'<','&lt;'),'>','&gt;') || '</h2><ul>' || group_concat(
           '<li><img src="https://' || t.host || '/favicon.ico" onerror="this.style.visibility=''hidden''"><a href="' || replace(replace(replace(replace(t.url,'&','&amp;'),'<','&lt;'),'>','&gt;'), '"', '&quot;') || '">' || replace(replace(replace(coalesce(nullif(t.title, ''), t.url),'&','&amp;'),'<','&lt;'),'>','&gt;')
           || '</a><small>' || replace(replace(replace(t.host,'&','&amp;'),'<','&lt;'),'>','&gt;') || '</small>', '') || '</ul>' AS section
  FROM cloud_tab_devices d
  JOIN (SELECT *, substr(substr(url, instr(url, '://') + 3), 1, instr(substr(url, instr(url, '://') + 3) || '/', '/') - 1) AS host FROM cloud_tabs ORDER BY position) t USING (device_uuid)
  GROUP BY d.device_uuid ORDER BY d.device_name
);
