module Compony
  module ModelFields
    class Anchormodel < Base
      # Takes an array of objects implementing the methods `label` and `key` and returns an array suitable for simple_form select fields.
      def self.collect(flat_array, label_method: :label, key_method: :key)
        return flat_array.map { |entry| [entry.send(label_method), entry.send(key_method)] }
      end

      def value_for(data, controller: nil, **_)
        return transform_and_join(data.send(@name), controller:) { |el| el&.label }
      end

      # Only accepts the keys of the Anchormodel class, such that a key no form offers is a bad request (400) rather than an error
      # on assignment (500). Blank is accepted, as the model decides whether the attribute may be empty. An attribute holding
      # several Anchormodels (`belongs_to_anchormodels`) takes an array of keys or a comma-separated string of keys.
      # A field whose model does not know it as an Anchormodel attribute keeps accepting any value.
      def schema_line
        am_attr = @model_class.try(:anchormodel_attributes)&.[](@name)
        return super if am_attr.nil?
        local_schema_key = @schema_key # Capture schema_key as it will not be available within the lambda
        key = Regexp.union(am_attr.anchormodel_class.all.map { |entry| entry.key.to_s })
        single_key_pattern = /\A#{key}?\z/
        if am_attr.multiple?
          key_list_pattern = /\A(?:#{key}(?:,#{key})*)?\z/
          return proc do
            any_of? local_schema_key do
              str pattern: key_list_pattern
              ary do
                list :string, pattern: single_key_pattern
              end
            end
          end
        else
          return proc { str? local_schema_key, pattern: single_key_pattern }
        end
      end

      def simpleform_input_hidden(form, _component, name: nil, **input_opts)
        if form.object
          selected_cst = form.object.send(@name)
          am_attr = form.object.class.anchormodel_attributes[@name]
          am_serializer = (am_attr.multiple? ? ::Anchormodel::ActiveModelTypeValueMulti : ::Anchormodel::ActiveModelTypeValueSingle).new(am_attr)
          input_opts[:input_html] ||= {}
          input_opts[:input_html][:value] = am_serializer.serialize(selected_cst)
        end
        return form.input name || @name, as: :hidden, **input_opts
      end

      def ransack_filter_name
        :"#{@name}_eq"
      end

      def ransack_filter_input(form, **input_opts)
        form.select(
          ransack_filter_name,
          self.class.collect(@model_class.anchormodel_attributes[@name].anchormodel_class.all),
          { include_blank: true },
          { class: input_opts[:filter_select_class] }
        )
      end
    end
  end
end
