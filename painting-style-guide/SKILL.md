---
name: painting-style-guide
description: "Turn a painting genre (watercolor, oil, Korean ink/colour painting and minhwa, abstract, cubism) into concrete material, texture, colour and composition traits plus image-prompt wording with exclusions. Use when the user names a painting style or asks how a genre looks or how to prompt it. 수채화, 유화, 한국화, 민화, 추상화, 입체파 화풍 프롬프트."
allowed-tools:
  - Read
---

# painting-style-guide

## Attribution

Genre facts below are paraphrased from institutional pages read directly on 2026-11-23 (no text copied): Tate Art Terms (watercolour, oil paint, impasto, abstract art, cubism, analytical cubism, synthetic cubism), 한국민족문화대백과사전 (민화 E0020370, 수묵화 E0031370, 화구 E0064558), and the University of Delaware art-conservation Kress entry on oil painting materials. `[LICENSE-UNCONFIRMED]` for those pages' text — consulted only, not vendored. Prompt wording is original and was **not** tested against an image generator.

## Core Laws

Follow `../_shared/CORE-LAWS.md` in full.

## What this skill is for

The user names a painting genre and wants to know what defines it or wants an image prompt in that style. It does not generate images and does not imitate a named living artist.

## Step 1: Pick one genre, one optional accent

Mixing is limited to one main genre plus one accent element. If the user asks for "abstract" with nothing else, ask for a sub-direction (lyrical colour field, geometric, gestural) and 2-3 colours — a bare "abstract" produces muddy output.

## Step 2: Use these traits (verified unless tagged)

- **Watercolor:** transparent water-soluble paint, usually on paper; the white paper provides the light and is often left unpainted. Wet-on-wet (paint onto wet paper) versus wet-on-dry are the two basic application modes (Tate). Soft bleeding edges versus crisp edges follows from that `[ASSUMPTION - unverified, confirm with user]`.
- **Oil:** pigment in a slow-drying oil such as linseed; slow drying allows blending and reworking (Tate). Impasto = thick paint showing brush or knife marks; glazing = thin transparent layers over a dry layer; alla prima = one wet session (Delaware).
- **Korean painting:** 수묵화 = ink only, tone from ink density (농담), spreading ink (발묵); a little light colour over ink is 수묵담채 (한국민족문화대백과). Colour painting uses mineral/natural pigments on paper or silk. 민화 = popular practical painting with repeated auspicious motifs such as tiger, magpie, peony, 책거리, direct unsophisticated expression (한국민족문화대백과). Whether 민화 is flat or follows a five-colour (오방색) scheme was **not** verified — do not assert either.
- **Abstract:** does not depict visual reality accurately; uses shapes, colours, forms and gestural marks (Tate). The lyrical / geometric / gestural split is a working taxonomy for prompting, not a Tate definition.
- **Cubism:** several viewpoints in one picture, flattened space (Tate). Analytical 1908-12: overlapping planes, muted black/grey/ochre. Synthetic about 1912-14: simpler shapes, brighter colour, collage of newsprint and patterned paper.

## Step 3: Write the prompt

Order: subject, then a compact **Visual DNA fingerprint**, then an exclusion line. The fingerprint records `medium/material / palette roles / shape language / composition grammar / surface character / signature motif / anti-defaults`. Assign colours by role (dominant, support, accent) instead of listing many colour names, and make the signature motif a repeatable visual device rather than a generic adjective such as "cinematic" or "beautiful". Anti-defaults name the common generator look that would erase the chosen identity, such as glossy 3D rendering, uniform digital airbrushing, centered poster symmetry, or an unrelated medium's texture.

If the user supplies an image, state its **reference role** before writing the prompt: identity/subject, style/material, or layout/composition. Say what may change and what must remain. Do not infer permission to copy a living artist's style from a reference.

Without a reference, draft three materially different fingerprint candidates, choose one with the user or state the selection criterion, and **change only one fingerprint variable per comparison** when testing alternatives. This keeps comparisons interpretable instead of changing palette, material, composition, and motif at once.

Typical exclusions include text, seals, faces, and a different medium's texture (e.g. `impasto` for a watercolor). For Korean traditional painting add `no calligraphy, no text, no seal stamps` — generators tend to add pseudo-text. State plainly that the wording is untested and the first result should be reviewed by the user.

## What this skill does not do

No living-artist style imitation. No claim about emotional or health effects of a style. No image generation (hand off to the user's chosen tool).

## Evaluation scenarios

1. User: "수채화 느낌 바다 그림 프롬프트" → one watercolor block (transparent, wet-on-wet, unpainted white paper) plus exclusions against impasto/opaque paint.
2. User: "민화풍으로 호랑이" → tiger/magpie motif wording, no asserted colour scheme, plus the no-text exclusion.
3. User: "추상화로 해줘" → asks for sub-direction and 2-3 colours before writing the prompt.
4. User asks for two distinctive prompts in the same genre → both keep the verified genre traits, but their material treatment, palette roles, composition grammar, surface character, and signature motif are visibly different rather than relying on generic cinematic defaults.
5. User supplies a reference image → the response names its reference role and separates what must remain from what may change before drafting the prompt.
