require "test_helper"

module Barcodes
  class Gs1CountryTest < ActiveSupport::TestCase
    test "a 13-digit barcode gives the countries of its GS1 prefix" do
      assert_equal %w[GB], Gs1Country.call("5000328657950")
      assert_equal %w[JP], Gs1Country.call("4903015560230")
      assert_equal %w[DE], Gs1Country.call("4018077680878")
      assert_equal %w[BR], Gs1Country.call("7891000100103")
    end

    test "a prefix shared by several countries gives all of them" do
      assert_equal %w[FR MC], Gs1Country.call("3017620422003")
      assert_equal %w[ES AD], Gs1Country.call("8410199010034")
      assert_equal %w[US CA], Gs1Country.call("0060410030462")
    end

    test "a 12-digit UPC is padded to 13 digits" do
      assert_equal %w[US CA], Gs1Country.call("038000184949")
    end

    test "short codes, longer codes and non-barcodes give no country" do
      assert_equal [], Gs1Country.call("00001422")
      assert_equal [], Gs1Country.call("40012345")
      assert_equal [], Gs1Country.call("10014879012826")
      assert_equal [], Gs1Country.call("A")
    end

    test "restricted, in-store, reserved, ISSN, ISBN and coupon prefixes give no country" do
      %w[0212345678901 0412345678901 2001234567890 2991234567890 6101234567890
         9771234567003 9781234567897 9791234567896 9811234567890 9901234567890].each do |code|
        assert_equal [], Gs1Country.call(code), code
      end
    end
  end
end
