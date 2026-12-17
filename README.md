# Mein KI-Wissen

Personal AI knowledge management and knowledge transfer website for GitHub Pages and Supabase.

## Setup
1. Run `sql/schema.sql` in your Supabase SQL Editor.
2. Create your Supabase Auth user and add its UUID to `public.owners` using the SQL instructions.
3. Set the Supabase project URL and publishable key in `js/config.js`. Never use a service role key.
4. Enable GitHub Pages when ready.

Only use non-confidential information approved for external hosting. The database and authentication must be configured and tested before use.

## Knowledge import
Paste JSON using `{ "version": 1, "entries": [{ "title": "Topic", "category": "AI", "blocks": [{ "type": "paragraph", "text": "Explanation" }] }] }`.

This project is not an official Audi application.