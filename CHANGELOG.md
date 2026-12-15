# unreleased

- Fix the autodetected destroy preventions (closes #7). An STI subclass now detects its own `restrict_with_*` associations
  even if its parent model was checked first, and `List` applies the preventions of STI subclasses to their rows. The
  batched check on `List` pages matched dependents by `id` and missed or wrongly found them for associations with
  `primary_key:`; it now uses that key. Polymorphic `as:` associations are batched as well (one query instead of one per
  row).

- Show a minimal component and a pre-built one in the README (closes #17).

- Document how numeric form inputs get `min`/`max` from the model's numericality validator (closes #11): SimpleForm's
  `min_max` component does it, provided the app's wrapper has `b.use :min_max` (SimpleForm's generated initializer only has
  `b.optional :min_max`, which leaves the limits off). See the form guide.

- Add a default `ransackable_associations` to `Compony::ModelMixin` returning `[]` (closes #21). Ransack 4+ raises when a
  searched model does not define it, so every `List` with filters or sorting failed unless the app defined it itself. Apps
  that define `self.ransackable_associations(_auth_object = nil) = []` in `ApplicationRecord` can drop that workaround;
  models that search through associations keep overriding it.
- Develop and test on Ruby 4.0.10 (was 3.4.9), with the Gemfile.lock locked by Bundler 4.0.20. The gem itself still
  requires Ruby 3.3.5 or newer.
- Require CanCanCan `~> 3.7.1` (was `~> 3.6.1`). CanCanCan 3.7 changes how abilities are evaluated, see its
  [CHANGELOG](https://github.com/CanCanCommunity/cancancan/blob/develop/CHANGELOG.md#370); the steps below cover what
  matters for Compony apps.
- Add `Compony.readable_attributes(ability, action, subject)`: the attributes an ability may read, including the primary
  key. CanCanCan 3.7's `permitted_attributes` no longer lists `id`, which would have hidden every `id` column in `List`
  and `Show` and made Ransack silently drop the `List` default sorting `'id asc'` (the list then had no `ORDER BY`).
  `List`, `Show` and the default `ransackable_attributes` use it now. Forms keep using `permitted_attributes`, so the
  primary key stays out of mass assignment.

- Reject unknown Anchormodel keys in forms and answer rejected form params with 400 Bad Request instead of 500. The
  `schema_line` of an `:anchormodel` field now only accepts the keys of the field's Anchormodel class or blank (one key,
  or for `belongs_to_anchormodels` an array of keys or a comma-separated string of keys); before, it accepted any value and
  an unknown key raised on assignment. A field whose model has no such Anchormodel attribute accepts any value as before.
  Compony also registers `Schemacop::Exceptions::ValidationError` as `:bad_request` in
  `config.action_dispatch.rescue_responses`, so every app answers params its form schemas reject with 400. Apps handling
  that error with `rescue_from` are unaffected; per-form key checks written as `schema_line` can go.

## Steps to take

- Wherever your app reads `current_ability.permitted_attributes(...)` to decide what to *display, filter or sort* (own
  list or show components, serializers, search), call `Compony.readable_attributes(current_ability, ...)` instead, or
  `id` disappears there. Keep `permitted_attributes` where it decides what may be *assigned*.
- Review every `cannot` rule with conditions on a nullable column: `accessible_by` can now return more records for it.
  Check with a user the rule applies to that the lists of those models still hide the rows with `NULL` there that must
  stay hidden.
- Review abilities that use String actions, or `authorize!(action_name, ...)`: String actions now go through aliases
  like Symbols, so `can :read` also allows `'show'` and `'index'`.
- Review `has_many :through` rules with a scope and rules whose scope constrains an association's own column:
  `accessible_by` may now return fewer records there.
- If you subclassed or extended CanCanCan's `ControllerResourceLoader` / `...Builder` / `...Finder` /
  `...NameFinder` / `...Sanitizer`, move those overrides into a subclass of `CanCan::ControllerResource`.

# 0.12.0

- Remove all inline JavaScript, so Compony works under a Content Security Policy whose `script-src` allows only scripts
  carrying a nonce (a nonce never allows `onclick` attributes or `javascript:` URLs):
    - The `Form` component's submit button is now a real `<button type="submit">` rendered by the button style, instead
      of a link submitting the form in an `onclick` handler next to a hidden submit button for Return. The hidden button
      is gone.
    - Button styles accept `type:` (e.g. `button: { type: :submit }`) and then render a `<button>` of that type instead
      of a link. A disabled one (class `disabled`) gets the `disabled` attribute.
    - Add `Buttons::Link#link_or_button(inner_html, **html_opts)`, which renders the button's element: a `<button>` if
      `type:` was given, an `<a>` without `href` if no `href` was given (instead of `href="javascript:void(0)"`), a
      regular link otherwise. A button style given `type:` that does not render through it raises an error, as it would
      render a link that cannot submit the form.
    - Existing attachments of a multi-attachment field are listed with a ticked checkbox each instead of a "Remove" link
      that deleted the entry in an `onclick` handler. Unticking the box removes the attachment on save, as the removed
      entry did before. The i18n key `compony.model_fields.attachment.remove` is replaced by `keep_hint` (the
      checkbox's tooltip).
- Document how to set up Ransack for `List` filtering and sorting (closes #18): the gem in the Gemfile, the
  permission-based `ransackable_attributes` default from `Compony::ModelMixin`, and what the app still allowlists
  itself (`ransackable_associations`, `ransackable_scopes`, `auth_object` for its own `ransack` calls). See
  `doc/integrations.md`, "Ransack".

## Steps to take

- In every button style that overrides `content` and calls `link_to(@href, ...)` itself, render through
  `link_or_button` instead, e.g. `concat component.link_or_button(capture { span @label }, **@comp_opts)`. Otherwise
  every `Form` raises when rendering its submit button, and buttons without `href` keep rendering
  `href="javascript:void(0)"`, which `@href` still holds for such styles.
- If you override `compony.model_fields.attachment.remove` in your locales, translate `keep_hint` instead.

# 0.11.14

- Add `Compony.content_locales=`, the locales for which `multilang: true` generates suffixed fields in the model's
  `field`, the form's `field` and `schema_field`. Defaults to `I18n.available_locales`, so existing apps are unaffected.
  Set it when the app's locales differ from the languages its content is stored in, e.g. regional locales such as
  `:"de-CH"` with content stored per language. Accepts an array or a callable. See the form guide, "Content locales".

# 0.11.13

- Fix `value_for` raising `NoMethodError` for a field that answers with nil, e.g. a `:percentage` field whose value
  cannot be computed. Such a value is now rendered as nil instead of being handed to the type's transformation,
  which mirrors the behavior for enumerable values, whose nil entries have always been dropped.
- Add an RSpec test suite (`bundle exec rspec` / `rake spec`) with a dummy Rails app under `spec/dummy`,
  covering the module API, intents, feasibility, model fields, routing and the pre-built CRUD components.
  See `spec/README.md` for layout and version pins. New development dependencies: `rspec-rails`, `sqlite3`.

# 0.11.12

- Add Spanish (`es`) translations.

# 0.11.11

- Fix the `New` component's `method: :post` intent button (immediate create, no form) being hidden for
  non-admin users. The POST verb's `authorize` checked `can?(:create, @data)`, but the button-visibility
  probe (`standalone_access_permitted_for?`) evaluates `authorize` *without* running `load_data`, so
  `@data` is `nil` at probe time. CanCan rules that target the class (e.g. `can :create, PosTransaction`)
  do not match a `nil` subject, so the button vanished — while `can :manage, :all` (admins) still matched.
  Changed to `can?(:create, @data || data_class)`: instance check during a real POST (where `load_data`
  already set `@data`), class check during the probe — symmetric with the GET verb's `can?(:new, data_class)`.

# 0.11.10

- Fix `Compony.intent` (and thus `add` / `render_intent` for custom intents) raising `ArgumentError (given 0, expected 1+)` on Ruby 3.4+. The signature `def self.intent(intent_or_comp_args, ...)` required a leading positional; Ruby 3.4 completed keyword/positional separation, so a kwargs-only call (e.g. `add label: '...', name: :print, button: {...}`) no longer binds the keywords to that positional. Changed to `def self.intent(*args, **kwargs)`.
- Make feasibility much faster on index/list pages. The autodetected `restrict_with_exception` /
  `restrict_with_error` destroy preventions ran one existence query per row per dependent association
  (`record.assoc.any?`), causing N+1 queries when rendering destroy buttons for a whole page. The
  `List` component now batch-precomputes feasibility for the current page via the new
  `Model.precompute_feasibility(records, action)`, issuing a single `WHERE foreign_key IN (...)`
  existence query per dependent association regardless of row count. Associations that can't be safely
  batched (custom `prevent` blocks, polymorphic/through associations, owner-dependent scopes) transparently
  fall back to the previous per-record behavior, so results are unchanged - only the query count drops.

# 0.11.9

- Fix `standalone` overrides clobbering inherited `layout` / `skip_authentication` /
  `skip_forgery_protection`. A second `standalone` call (e.g. a subclass overriding a
  pre-built component) re-ran `StandaloneDsl` whose `to_conf` always emitted the hard
  defaults (`layout: true`, `skip_*: false`); `deep_merge!` then overwrote the value
  inherited from the parent. These now default to `nil` and the real defaults are only
  injected when `provide_defaults` is true (first call), so `compact` strips them on
  overrides and `deep_merge!` preserves the inherited value - mirroring `VerbDsl#to_conf`.
  Subclasses no longer need to repeat `layout :backend` just to keep it.
- Enhance documentation for better LLM support (and humans as well of course):
  - Documentation: add agent-oriented docs - `CLAUDE.md` primer, `doc/llms.txt` index,
    `doc/guide/dsl_reference.md`, `doc/guide/glossary.md`, `doc/guide/gotchas.md`,
    `doc/guide/example_advanced.md`, `doc/guide/patterns.md`, `doc/guide/cookbook.md`
    (task-indexed recipes). Thicken the thin pre-built
    component docs (Index, Show, List, WithForm). Fix stale docs: README guide index links
    (Virtual models, Edit), `pre_built_components.md` (wrongly claimed no Show/Index
    component; Edit link), and an `Edit` hook name in `edit.md` (`on_update_failed`).
  - Inline YARD: documented previously-bare DSL hooks (New/Edit/Destroy `on_*`) and added
    `@param`/`@return`/`@yield`/`@api` plus `@!group DSL` to the WithForm, Form,
    Resourceful, verb and standalone DSL methods. Comments only - no behavior change.
  - `.yardopts` now lists the guide pages as extra files so the whole guide (including
    the new agent docs) renders in the YARD/rubydoc reference, not just `lib/`.
  - Add `doc/integrations.md` (companion-gem map mirroring the gemspec) and
    `doc/guide/maintaining.md` (release / docs / dependency / anonymization policy);
    cross-link non-obvious DSL methods (e.g. `path`) to matching patterns.
  - Fix broken relative links: `generators.md` → `inheritance.md#best-practice` (was a
    doubled `./doc/guide/` path) and two wrong-depth links in `pre_built_components.md`
    (`../` → `./`). Full guide link/anchor set now verified (0 broken).
  - (Run `yard doc` to regenerate the HTML under `doc/` after doc changes.)

# 0.11.8

- Fix `Compony::VirtualModel#attributes` to include virtual attributes (declared via `attribute :foo, :type`). The `include ActiveModel::Attributes` was shadowing `ActiveType::VirtualAttributes#attributes`, so virtual attribute values were stored in `@virtual_attributes` but invisible to `#attributes`, breaking callers that use `model.attributes.slice(...)` or `model.attributes.select { ... }`.

# 0.11.7

- Relax anchormodel dependency, since anchormodel 0.4 is compatible

# 0.11.6

- Enhance output of component's `inspect`
- Add request context view helper `standalone_name`

# 0.11.5

- Replace deprecated `:unprocessable_entity` by `:unprocessable_content`
- In pre-built `:list` component, expose more details suitable for showing pagination information

# 0.11.4

- Internal refactoring of submit button
- Switch to anchormodel 0.3.0

# 0.11.3

- Enhance error message when attachment reflection is missing

# 0.11.2

- Harmonize authentication interface for the `:new` component
    - When called via GET, and pointing to it from `:index`, check for permission on the data class
    - When called via POST, check for permission on the model instance

# 0.11.1

- Fix wrong naming in changelog
- In pre-built `:new` component, switch authorization to the previously created data class and check for `new` in GET. This allows to:
    - Build intents with prepared data, e.g. `Compony.intent(:new, Post.new(user_id: @data.id), path: { post: { user_id: @data.id } })`
    - Make the `cancancan` ability watch for this, e.g. `can :manage, Post, user_id: user.id`

# 0.11.0

- Remove `resourceful_sub_comp` as the intent API has made it obsolete.
- Allow handling UUID style IDs in pre-built Show component
- Fix a bug in intents preventing overriding the feasibility target

## Steps to take

- Search for `resourceful_sub_comp` and replace those calls by `render_sub_comp` while passing `@data` as the second intent argument.

# 0.10.2

- Produce debug output when skipping an intent due to a NameError
- When intents are given both a model (through data) and a family name (through the second argument), prefer the family name to find out the component class

# 0.10.1

- Implement intent to always return the path it was initialized with in case the argument was given

# 0.10.0

- Fix a bug in error message for `comp_class_for!`
- Replace `color` and `icon` by `button`. This new component DSL call provides defaults for `button` options when intents render, similar to `label`.
- Allow blank intents (intents that have no component), useful for creating custom buttons within exposed intents.
- Accept argument `turbo_frame` in `render_sub_comp`
- Fix a problem with translations when fastgettext is not installed
- Update `Compony::Components::List`:
    - Fix a problem where disabling only filtering caused a crash
    - Distinguish between boolean setters and `skip_` prefixes
    - Replace `row_action` by `row_intent`
- Rename `ExposedIntentsDsl` to `ManageIntentsDsl`, allow passing options and ignore `add` call if the target component is not defined

## Steps to take

- In your components, replace code like `icon :eye` by: `button(:icon){ :eye }` or `button(:icon){|_| :eye }` (the latter in the resourceful case)
- In your components, replace code like `color :danger` by: `button(:color){ :danger }` or `button(:color){|_| :danger }` (the latter in the resourceful case)
- Check all your `List` components, as the interface has changed:
    - `skip_` DSL calls have been replaced by boolean writers.
    - `row_action` has been replaced by `row_intents` which renders intents using `add` and `remove`.

# 0.9.0

- Enhance Intent API:
    - Make `style` a property of the Intent rather than a button option.
    - No longer allow arbitrary options for building intents. Instead, options for buttons must be wrapped in `button: { class: '...' }`.

## Steps to take

- Replace code like `button: { style: :link }` by simply `style: :link`
- Make sure that code like `button: { label: ... }` becomes simply: `label: ...`
- Make sure that all kwargs in intents meant for buttons are wrapped in `button: { ... }`.

# 0.8.1

- Fix a problem in List resulting in `data_class` being read too early

# 0.8.0

Be advised that this version brings major interface changes that will break existing applications. When upgrading, carefully follow sthe steps unter "Steps to take" and test your application thoroughly.

- Add `render_sub_comp` helper
- Major API change: implement `Compony::Intent` as discussed in Issue #14:
    - Rewire many pure helpers to use intents instead, greatly cleaning up their interface
    - Remove pure helpers `rails_action_name`, `path_helper_name`, `comp_cst` and `family_cst`
    - Remove `button_defaults` and associated logic, as it was rarely used
    - Remove `Compony::Components::Button` and replace it by `Compony::Components::Buttons::Link` and `Compony::Components::Buttons::CssButton`
    - Remove `Compony.button`, `compony_button` and `compony_link`
    - Use intents in `sub_comp` and thus also in `resourceful_sub_comp`, allowing tho write something like `sub_comp :list, user.quotes`
- Update documentation

## Steps to take

- Make sure you no longer use the following methods that have been removed:
    - `Compony.rails_action_name`
    - `Compony.path_helper_name`
    - `Compony.button_defaults`
    - `Compony.with_button_defaults`
    - `Compony.button_component_class=` (replace by button styles, see documentation)
    - `Component.comp_cst` (replace by `comp_name`)
    - `Component.family_cst` (replace by `family_name`)
- If using custom buttons, inherit from `Compony::Components::Buttons::Link` and adjust code as needed. Register your button with `Compony.register_button_style` and consider setting `Compony.default_button_style=`.
- Search for each following keywords in your application and replace it as follows:
    - Replace root actions (`action ... do` and `skip_action`)  by exposed intents (see documentation).
    - Replace `render_actions` or `compony_actions` by a custom loop of the kind `Compony.root_comp&.exposed_intents&.map { |i| i.render(controller) }`
    - Replace buttons and change any `params:` to `path:`; as well as `label_format` or `label_opts: { format: ... }` by something like: `render_intent(:show, @data, button: { label: { format: :short } })`:
      - `Compony.button` was typically used in a component's root actions and should thus already have been replaced in the previous step.
      - Replace `compony_button` by `render_intent`
      - Replace `compony_link` by `render_intent` and pass `button: { style: :link }` as an argument
- Enhancement: Consider replacing patterns like `sub_comp(Components::Quotes::List, data: user.quotes).render(controller)` by `render_sub_comp(:list, user.quotes)`.

# 0.7.1

- Implement `Compony::VirtualModel` and document it in the Readme file
- Break up documentation into separate files

# 0.7.0

- Rename Component's internal `path` to `id_path` to distinguish it from Rails paths, as well as `path_hash` to `id_path_hash`
- (internal change): switch `WithForm`'s default `submit_path` block to `Compony.path` logic
- Implement new component DSL method `path`, closes #13
    - The method allows components to define the path pointing towards them (the default behavior corresponds to that of `Compony.path` of previous versions)
    - Adjust `Compony.path` to instanciate the target component and use the `path` block rather than come up with the path on its own

## Steps to take

- If using the methods formerly called `path` or `path_hash`, rename them to `id_path` respectively `id_path_hash`.

# 0.6.4

- Replace Feasibility's error message generation in case of dependent errors by a logic that fits fastgettext's modern pluralization

# 0.6.3

- Restrict multi-attachments to upload only when the form's object is a new record

# 0.6.2

- Change download link label of attachments from "Download" to the actual filename
- Support multiple attachments by providing a simple UI for adding and removing attachments

# 0.6.1

- Implement `default_sorting` in `Compony::Components::List`

# 0.6.0

- Implement `Compony::Components::Show`
- Implement `Compony::Components::Index` and `Compony::Components::List`

# 0.5.9

- Fix a bug in generator that was introduced with the previous commit

# 0.5.8

- Apply most recent rubocop recommendations
- Update rubocop
- #10: Implement feasibility framework for links
- Support `BaseComponents`

# 0.5.7

- Fix a minor bug causing unnecessary param `id` to be added to the path after creating or updating when redirecting back to the index component

# 0.5.6

- Allow overriding the label in the view helper `compony_link`

# 0.5.5

- Support `has_one` associations for feasibility

# 0.5.4

- Fix a failure description in Form
- Support `multilang: true` in `ModelMixin`'s and `Form`'s `field` call, as well as in `Form`'s `schema_field`
- Allow customizing parameters for form builder
- Implement `skip_forgery_protection!`

# 0.5.3

- Support `standalone_name` in `Compony.button` and `compony_link`
- Support passing component classes directly to `compony_link`
- Support `button_params` in regular buttons
- Support `value` in submit buttons
- Support `disable!` and `disabled: true` in Form, disabling all inputs

# 0.5.2

- Add `constraints` to `standalone`
- Add `scope` and `scope_args` to `standalone`
- Set default `label_method` to `label` when generating a `simple_form` input for `:association`

# 0.5.1

- Correctly handle `ActiveType::Object` virtual fields in Rails 7.2

# 0.5.0

- Require Ruby 3.3.5 and Rails 7.2.1
- Update Gems Compony depends on (this is to ensure all Compony users have versions Compony is frequently tested against)

## Steps to take

- Update your application to Ruby 3.3.5 and Rails 7.2.1. For instance, if you are running an rbenv setup, these would be typical steps involved:
  - set `rbenv local 3.3.5` and perhaps restart your editor (in particular with VS code)
  - In your Gemfile:
    - switch ruby version to `3.3.5`
    - switch Rails version to `7.2.1`
  - Run bundler:
    - Update bundler itself: `bundle update --bundler`
    - Run `bundle update` or `bundle update --conservative` depending on your preference.
- Check for warnings and react accordingly

# 0.4.1

- Allow the argument `standalone_name` in button and path helper
- Provide family and comp name accessors in the static context as well for convenience
- Make `Compony.path` accept a component class as well
- Make Compony.button accept a component as well. Works in combination with passing a model.
- Fix a bug that caused an override of input option arguments if the `accept` parameter is present

# 0.4.0

- Support Cancancan's `accessible_attributes`
  - Cancancan has fixed https://github.com/CanCanCommunity/cancancan/issues/838
  - Automatically declare all fields as ActiveModel attributes
    - When using this feature together with ActiveType, be sure to add `include ActiveModel::Attributes` at the top of your virtual models.
    - Due to Rails' implementation of `authenticate_by`, `:password` and `:password_confirmation` can not be attributes and thus should no longer be declared as fields in your applications.
      - To handle password fields in forms, `pw_field` and `schema_pw_field` were added
  - Require `cancancan_action` for every Form, respectively `form_cancancan_action` for every WithForm
  - Filter form fields by Cancancan action, effectively providing per-field authorization
  - Attention, this feature is only used when using `field` and `schema_field`, it will not affect custom inputs or schema lines.
  - Require Ruby 3.2.2

## Steps to perform

- If using ActiveType, add `include ActiveModel::Attributes` at the top of your virtual models.
- In your User model, remove `field :password` and `field :password_confirmation`
  - If on login, you get the ArgumentError "One or more password arguments are required", you have forgotten to do this.
- In your User Form:
  - replace `concat field :password` by `concat pw_field :password`
  - replace `concat field :password_confirmation` by `concat pw_field :password_confirmation`
  - replace `schema_field :password` by `schema_pw_field :password`
  - replace `schema_field :password_confirmation` by `schema_pw_field :password_confirmation`
- Make sure your forms work as expected, as cancancan action is now required (see above).
  - Either supply the appropriate action (e.g. `:edit` or `:new`), or pass `nil` to disable per-field authorization for a form.

# 0.3.3

- In `RequestContext`, distinguish between `content` and `content!`, where the first allows for missing content blocks.

# 0.3.2

- Add label content block to edit component
- Introduce `remove_content!` and make its non-bang pendant tolerate missing blocks

# 0.3.1

- In `NaturalOrdering`, tolerate omitting payload only if it's an override
- In `content`, tolerate omitting block if it's an override
- Instanciate a fresh ActionView `output_buffer` when rendering nested content to prevent double render errors
- Reshape `Destroy` and `Form` components to provide more fine-grained content blocks that can be selectively overridden
- Implement `remove_content` which allows removing a previously defined content block (useful for usage in subclasses)

# 0.3.0

- Internals:
  - Change internal parameter handling in edit and update (now use validated params only)
  - Create `NaturalOrdering` which provides an interface for the `action` call behavior
  - Switch actions to `NaturalOrdering`
  - Remove redundant code
- Remove `Component`'s dynamic `comp_class_for` and `comp_class_for!`
- Switch `content` to `NaturalOrdering`, enabling `before:`
  - Remove `add_content`
- Switch `before_render` to `NaturalOrdering`, allowing having multiple `before_render` blocks and overwriting them selectively
  - This change is backwards-compatible as the default behavior of `before_render` is to overwrite `:main`.
- Implement nesting of content blocks, as described in README.md -> "Nesting content blocks, calling a content block from another"

## Steps to take

- Search for `comp_class_for` and `comp_class_for!` and replace them by `Compony.comp_class_for` and `Compony.comp_class_for!`
- Search for `add_content` and replace it by `content` along with a name. If you used an index in `add_content`, replace it by `before:` (see documentation)

# 0.2.3

- Support collection of Anchormodels in hidden input

# 0.2.2

- Adjust gemspec
- Generate documentation
- Add VERSION file
- Replace custom anchormodel field implementation by Anchormodel's new implementation of SimpleForm Input

# 0.2.1

- Fix a bug where the app crashed on HEAD verb
- Show more details about failing authorization block
- Implement `submit_path` DSL call for WithForm
- Add French translation
- Implement `skip_autofocus` in Form
- Allow partial override of standalone verb configs. Example:
  ```ruby
    verb :get do
      authorize { true }
    end
    verb :post do
      authorize { true }
      # Parent class implements more logic here, which will no longer be overwritten by calling `verb :post`.
    end
  ```

# 0.2.0

- Cleanup old code
  - Remove `check_config!` that was barely used

# 0.1.1

- Support and force Rails 7.1.2

## Steps to perform

- in `config/application.rb`, replace `config.load_defaults 7.0` by `config.load_defaults 7.1` and add:
  ```ruby
    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w(assets tasks))
  ```

# 0.1.0

- Remove (hopefully) obsolete database safeguard in `resolve_association!` as we should no longer be accessing the DB.
- BREAKING: Remove `primary_key_type` and tolerate int and str as primary and foreign key in all params.
  - This fixes a bug introduced in 0.0.10 breaking polymorphic relations.
- Support Rails 7.1
  - No longer rely on `controller.response.body.blank?` but use `controller.response_body.nil?` instead

## Steps to perform

- Remove any calls to `primary_key_type`

# 0.0.9

Do not use.

- Support forms with references to tables with uuid type primary key
- Support for `owned_by` in model:
  - Smart redirect
  - Auto-generate a back / cancel button
- Add `clear_standalone!` to components
- Allow passing an array to `prevent` to prevent multiple actions at once
- Add features `Compony.content_before_root_comp` and `Compony.content_after_root_comp`
- Add new field kind percentage

## KNOWN BUGS

- This version breaks polymorphic relations.

# 0.0.8

- Support selecting anchormodel inputs via radio buttons
- Fix `value_for` for associations to elements that have no show component
- Fix spacing problem with invisible action buttons
- Pass the controller as argument to action buttons
- Support option `:label` in `value_for` of date and datetime, support superfluous options in association
- Support argument list in form generator
- Create new model field type :color

# 0.0.7

- Fix `standalone_access_permitted_for?` check for buttons pointing to non-get verbs

# 0.0.6

- Fix a bug that breaks hidden fields of type reference
- Add dynamic method "field" to model mixin
- Tolerate and skip actions that do not define buttons, allows for dynamic action skipping
- Fix `value_for` for boolean fields when they are nil
- BREAKING: Rename `on_created` to `on_created_respond`, `on_updated` to `on_updated_respond`, and `on_destroyed` to `on_destroyed_respond`
  - New hooks `on_created`, `on_updated`, and `on_destroyed` are called before their `_respond` counterpart
- Fix a bug in Attachment Field
- Support overriding simpleform name by providing `name:` as an argument to field.simpleform_input
- In ModelField Anchormodel, tolerate "value" as input_html key and infer correct constant, allow form.object to be missing

# 0.0.5

- Fix row bug for Email field type
- Auto-focus first non-hidden element in forms
- Add field type :url
- Automatically set the correct class when generating known components
- Add generator `components` that is able to mass-produce the most used components
- Make fields point to the correct `model_class` in case of STI
- Support hidden Anchormodel fields

## KNOWN BUGS

- Breaks hidden fields of type reference

# 0.0.4

- Unscope the namespace of resourceful components
- Add field type :email

## Steps to take

- When inheriting from components, replace `Components::Resourceful::...` by `Components::...`

# 0.0.3

- Tolerate nil anchormodels
- Fix a nil pointer bug in namespace management

# 0.0.2

- Add new model field `Attachment`
- Slightly extend documentation
- Update `Gemfile.lock`

# 0.0.1

First version