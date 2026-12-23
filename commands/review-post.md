---
description: Review a blog post (or every published post) against the publishing standard and give a verdict before it goes public.
---

The user wants to know whether a post is ready for their public blog.

Load the **second-brain** skill and follow `references/blog-review.md`. That file is the single source of
truth for the checks, the verdict, and the report format — do not restate them here.

Command-specific behavior only:

- **Scope:** `$ARGUMENTS` may be a Notion link, a title, or "전체" (every page with `Publish` on). With
  no argument, review the post most recently written or discussed in this conversation; if there is
  none, ask which one.
- **Read-only:** this command reports. It does not edit the page or change `Publish` until the user answers.
