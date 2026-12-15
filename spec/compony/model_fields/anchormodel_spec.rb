require 'anchormodel'

RSpec.describe Compony::ModelFields::Anchormodel do
  let(:color_class) do
    Class.new(Anchormodel).tap do |klass|
      klass.new(:red)
      klass.new(:dark_blue)
    end
  end
  let(:model_class) do
    am_class = color_class
    Class.new(ApplicationRecord) do
      self.table_name = 'users'
      def self.name = 'Painting'
      include Anchormodel::ModelMixin

      belongs_to_anchormodel :color, am_class, optional: true, model_methods: false
      belongs_to_anchormodels :colors, am_class, model_methods: false
    end
  end

  # Validates `value` against the schema line of `field_name` as a form does, wrapped in the hash of the params.
  def validate(field_name, value)
    schema_line = described_class.new(field_name, model_class).schema_line
    schema = Schemacop::Schema3.new(:hash) { instance_exec(&schema_line) }
    return schema.validate!({ field_name.to_s => value })
  end

  describe 'schema_line of a single Anchormodel' do
    it 'accepts a key of the Anchormodel class' do
      expect(validate(:color, 'dark_blue')).to eq('color' => 'dark_blue')
    end

    it 'accepts blank and nil, leaving presence to the model' do
      expect { validate(:color, '') }.not_to raise_error
      expect { validate(:color, nil) }.not_to raise_error
    end

    it 'rejects a key the Anchormodel class does not have' do
      expect { validate(:color, 'redANS5WNvx') }.to raise_error(Schemacop::Exceptions::ValidationError)
      expect { validate(:color, 'red,dark_blue') }.to raise_error(Schemacop::Exceptions::ValidationError)
    end

    it 'rejects an array' do
      expect { validate(:color, ['red']) }.to raise_error(Schemacop::Exceptions::ValidationError)
    end
  end

  describe 'schema_line of multiple Anchormodels' do
    it 'accepts an array of keys including the blank entry a multiple select sends' do
      expect { validate(:colors, ['', 'red', 'dark_blue']) }.not_to raise_error
    end

    it 'accepts a comma-separated string of keys as the hidden input holds them' do
      expect { validate(:colors, 'red,dark_blue') }.not_to raise_error
      expect { validate(:colors, 'red') }.not_to raise_error
    end

    it 'accepts blank and nil' do
      expect { validate(:colors, '') }.not_to raise_error
      expect { validate(:colors, []) }.not_to raise_error
      expect { validate(:colors, nil) }.not_to raise_error
    end

    it 'rejects an unknown key in an array or in a string' do
      expect { validate(:colors, %w[red green]) }.to raise_error(Schemacop::Exceptions::ValidationError)
      expect { validate(:colors, 'red,green') }.to raise_error(Schemacop::Exceptions::ValidationError)
      expect { validate(:colors, 'red,') }.to raise_error(Schemacop::Exceptions::ValidationError)
    end
  end

  describe 'schema_line of a field that is not an Anchormodel attribute of its model' do
    it 'accepts any value as before' do
      expect { described_class.new(:color, User).schema_line }.not_to raise_error
      schema_line = described_class.new(:color, User).schema_line
      schema = Schemacop::Schema3.new(:hash) { instance_exec(&schema_line) }
      expect(schema.validate!({ 'color' => 'anything' })).to eq('color' => 'anything')
    end
  end

  it 'makes Rails answer a rejected form param with 400 Bad Request' do
    expect(ActionDispatch::ExceptionWrapper.status_code_for_exception('Schemacop::Exceptions::ValidationError')).to eq(400)
  end
end
