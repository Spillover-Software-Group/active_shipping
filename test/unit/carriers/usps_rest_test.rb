require 'test_helper'

class USPSRestTest < ActiveSupport::TestCase
  RATES_RESPONSE = {
    "rateOptions" => [
      { "totalPrice" => 19.70, "rates" => [{ "mailClass" => "USPS_GROUND_ADVANTAGE", "processingCategory" => "MACHINABLE", "rateIndicator" => "SP", "priceType" => "RETAIL", "price" => 19.70 }] },
      { "totalPrice" => 27.45, "rates" => [{ "mailClass" => "PRIORITY_MAIL", "processingCategory" => "MACHINABLE", "rateIndicator" => "SP", "priceType" => "RETAIL", "price" => 27.45 }] }
    ]
  }.to_json

  def setup
    # usps_rest logs through Rails.logger; the gem's test suite has no Rails
    unless defined?(::Rails)
      Object.const_set(:Rails, stub(logger: stub_everything))
      @stubbed_rails = true
    end
    @carrier = USPSRest.new(client_id: 'id', client_secret: 'secret')
    @carrier.stubs(:access_token).returns('token')
    @origin = Location.new(country: 'US', zip: '10001')
    @destination = Location.new(country: 'US', zip: '78751')
    @package = Package.new(32, [10, 8, 6], units: :imperial)
  end

  def teardown
    Object.send(:remove_const, :Rails) if @stubbed_rails
  end

  def test_find_rates_requests_retail_prices
    @carrier.expects(:ssl_post).with do |url, body, _headers|
      url.end_with?('/prices/v3/total-rates/search') && JSON.parse(body)['priceType'] == 'RETAIL'
    end.returns(RATES_RESPONSE)

    response = @carrier.find_rates(@origin, @destination, [@package])

    assert response.success?
    assert_equal({ "USPS_GROUND_ADVANTAGE" => 1970, "PRIORITY_MAIL" => 2745 },
      response.rates.map { |r| [r.service_code, r.total_price] }.to_h)
  end
end
