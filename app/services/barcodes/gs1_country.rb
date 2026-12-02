module Barcodes
  # The countries of a barcode's GS1 prefix, as ISO 3166-1 alpha-2 codes.
  #
  # The prefix tells which GS1 Member Organisation issued the company prefix, so it
  # hints at where the product is marketed (not where it is made). Codes that are
  # not GTIN-13 (or GTIN-12, padded), and prefixes that name no country, give [].
  class Gs1Country
    GTIN13_LENGTH = 13
    SHORT_CODE_MAX_LENGTH = 8
    PREFIX_LENGTH = 3

    # From the official GS1 list, https://www.gs1.org/standards/id-keys/company-prefix
    # (read on 2026-12-02). One entry per GS1 Member Organisation, with the countries
    # it covers. Prefixes left out (restricted circulation 020-029, 040-049 and
    # 200-299, reserved, future MOs, Global Office, GTIN-8, ISSN 977, ISBN 978-979,
    # refund receipts 980, coupons 981-983 and 99x) name no country.
    PREFIXES = {
      # GS1 US also serves Canadian companies.
      "001".."019" => %w[US CA],
      "030".."039" => %w[US CA],
      "060".."139" => %w[US CA],
      "300".."379" => %w[FR MC],
      "380".."380" => %w[BG],
      "381".."381" => %w[XK],
      "383".."383" => %w[SI],
      "385".."385" => %w[HR],
      "387".."387" => %w[BA],
      "389".."389" => %w[ME],
      "400".."440" => %w[DE],
      "450".."459" => %w[JP],
      "460".."469" => %w[RU],
      "470".."470" => %w[KG],
      "471".."471" => %w[TW],
      "474".."474" => %w[EE],
      "475".."475" => %w[LV],
      "476".."476" => %w[AZ],
      "477".."477" => %w[LT],
      "478".."478" => %w[UZ],
      "479".."479" => %w[LK],
      "480".."480" => %w[PH],
      "481".."481" => %w[BY],
      "482".."482" => %w[UA],
      "483".."483" => %w[TM],
      "484".."484" => %w[MD],
      "485".."485" => %w[AM],
      "486".."486" => %w[GE],
      "487".."487" => %w[KZ],
      "488".."488" => %w[TJ],
      "489".."489" => %w[HK],
      "490".."499" => %w[JP],
      "500".."509" => %w[GB],
      "520".."521" => %w[GR],
      "528".."528" => %w[LB],
      "529".."529" => %w[CY],
      "530".."530" => %w[AL],
      "531".."531" => %w[MK],
      "535".."535" => %w[MT],
      "539".."539" => %w[IE],
      "540".."549" => %w[BE LU],
      "560".."560" => %w[PT],
      "569".."569" => %w[IS],
      "570".."579" => %w[DK FO GL],
      "590".."590" => %w[PL],
      "594".."594" => %w[RO],
      "599".."599" => %w[HU],
      "600".."601" => %w[ZA],
      "603".."603" => %w[GH],
      "604".."604" => %w[SN],
      "605".."605" => %w[UG],
      "606".."606" => %w[AO],
      "607".."607" => %w[OM],
      "608".."608" => %w[BH],
      "609".."609" => %w[MU],
      "611".."611" => %w[MA],
      "613".."613" => %w[DZ],
      "615".."615" => %w[NG],
      "616".."616" => %w[KE],
      "617".."617" => %w[CM],
      "618".."618" => %w[CI],
      "619".."619" => %w[TN],
      "620".."620" => %w[TZ],
      "621".."621" => %w[SY],
      "622".."622" => %w[EG],
      "624".."624" => %w[LY],
      "625".."625" => %w[JO],
      "626".."626" => %w[IR],
      "627".."627" => %w[KW],
      "628".."628" => %w[SA],
      "629".."629" => %w[AE],
      "630".."630" => %w[QA],
      "631".."631" => %w[NA],
      "632".."632" => %w[RW],
      "640".."649" => %w[FI],
      "680".."681" => %w[CN],
      "690".."699" => %w[CN],
      "700".."709" => %w[NO],
      "729".."729" => %w[IL],
      "730".."739" => %w[SE],
      "740".."740" => %w[GT],
      "741".."741" => %w[SV],
      "742".."742" => %w[HN],
      "743".."743" => %w[NI],
      "744".."744" => %w[CR],
      "745".."745" => %w[PA],
      "746".."746" => %w[DO],
      "750".."750" => %w[MX],
      "754".."755" => %w[CA],
      "759".."759" => %w[VE],
      "760".."769" => %w[CH LI],
      "770".."771" => %w[CO],
      "773".."773" => %w[UY],
      "775".."775" => %w[PE],
      "777".."777" => %w[BO],
      "778".."779" => %w[AR],
      "780".."780" => %w[CL],
      "784".."784" => %w[PY],
      "786".."786" => %w[EC],
      "789".."790" => %w[BR],
      "800".."839" => %w[IT SM VA],
      "840".."849" => %w[ES AD],
      "850".."850" => %w[CU],
      "858".."858" => %w[SK],
      "859".."859" => %w[CZ],
      "860".."860" => %w[RS],
      "865".."865" => %w[MN],
      "867".."867" => %w[KP],
      "868".."869" => %w[TR],
      "870".."879" => %w[NL],
      "880".."881" => %w[KR],
      "883".."883" => %w[MM],
      "884".."884" => %w[KH],
      "885".."885" => %w[TH],
      "887".."887" => %w[LA],
      "888".."888" => %w[SG],
      "890".."890" => %w[IN],
      "893".."893" => %w[VN],
      "896".."896" => %w[PK],
      "899".."899" => %w[ID],
      "900".."919" => %w[AT],
      "930".."939" => %w[AU],
      "940".."949" => %w[NZ],
      "955".."955" => %w[MY],
      "958".."958" => %w[MO]
    }.freeze

    def self.call(code)
      new(code).call
    end

    def initialize(code)
      @code = code.to_s
    end

    def call
      return [] unless @code.match?(/\A\d+\z/)

      significant = @code.sub(/\A0+/, "")
      return [] unless significant.length.between?(SHORT_CODE_MAX_LENGTH + 1, GTIN13_LENGTH)

      prefix = significant.rjust(GTIN13_LENGTH, "0")[0, PREFIX_LENGTH]
      PREFIXES.find { |range, _| range.cover?(prefix) }&.last || []
    end
  end
end
