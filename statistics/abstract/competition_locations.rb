module CompetitionLocations
  # These WCA country IDs cover multiple locations. Results do not identify
  # which venue a competitor attended.
  MULTI_COUNTRY_IDS = %w(XA XE XF XM XN XO XS XW).freeze

  def multi_country_competition
    "competition.country_id IN ('#{MULTI_COUNTRY_IDS.join("', '")}')"
  end
end
