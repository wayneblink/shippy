(author "dblink")
(why "Faker fake-data library")

(mount Std)

(add
  (type Rng (doc "Mutable Park-Miller pseudo-random generator state.")
    (record (.state (mut Int))))

  (fn seed (doc "Create a deterministic generator from an integer seed.")
    ((n Int)) (returns Rng)
    (Rng .state (normalize_seed n)))

  (fn normalize_seed
    (doc "Map any integer seed into the generator's 1..2147483646 range.")
    ((n Int)) (returns Int)
    (do
      (let m (Std.Int.modulo n 2147483646))
      (if (< m 0) (+ m 2147483647) (+ m 1))))

  (fn next (doc "Advance the generator and return a value in 1..2147483646.")
    ((rng (at (local) Rng))) (returns Int)
    (do
      (set (.state rng) (Std.Int.modulo (* (.state rng) 48271) 2147483647))
      (.state rng)))

  (fn int (doc "Return an integer between `min` and `max`, inclusive.")
    ((rng (at (local) Rng)) (?min Int (= 0)) (?max Int (= 100))) (returns Int)
    (do (let span (+ (- max min) 1)) (+ min (Std.Int.modulo (next rng) span))))

  (fn float (doc "Return a float in `min..max`.")
    ((rng (at (local) Rng)) (?min Std.Float (= 0.0)) (?max Std.Float (= 1.0)))
    (returns Std.Float)
    (+ min (* (/ (Std.Float.from_int (next rng)) 2147483647.0) (- max min))))

  (fn bool (doc "Return a random boolean.") ((rng (at (local) Rng)))
    (returns Bool)
    (== (Std.Int.modulo (next rng) 2) 1))

  (test "seed is reproducible"
    (do (let a (seed 42)) (let b (seed 42)) (#expect (== (next a) (next b)))))

  (test "int stays in range"
    (do
      (let rng (seed 7))
      (let n (int rng (~min 10) (~max 12)))
      (#expect (&& (>= n 10) (<= n 12)))))

  (fn pick (doc "Pick an element from a non-empty array.")
    ((rng (at (local) Rng)) (items (Std.Array String))) (returns String)
    (Std.Array.at items (int rng (~min 0) (~max (- (Std.Array.len items) 1)))))

  (module Lorem (doc "Lorem ipsum words, sentences, and paragraphs.")
    (let word_bank
      [
        "lorem"
        "ipsum"
        "dolor"
        "sit"
        "amet"
        "consectetur"
        "adipiscing"
        "elit"
        "sed"
        "do"
        "eiusmod"
        "tempor"
        "incididunt"
        "ut"
        "labore"
        "et"
        "dolore"
        "magna"
        "aliqua"
        "enim"
        "ad"
        "minim"
        "veniam"
        "quis"
        "nostrud"
        "exercitation"
        "ullamco"
        "laboris"
        "nisi"
        "aliquip"
        "ex"
        "ea"
        "commodo"
        "consequat"
      ])

    (fn word (doc "Return one lorem word.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng word_bank))

    (fn words (doc "Return a list of lorem words.")
      ((rng (at (local) Rng)) (?count Int (= 3))) (returns (Std.Array String))
      (do
        (let (mut out) (Std.Array.empty))
        (let (mut i) 0)
        (while (< i count)
          (do (set out (Std.Array.push out (word rng))) (set i (+ i 1))))
        out))

    (fn sentence (doc "Return a capitalized lorem sentence.")
      ((rng (at (local) Rng)) (?word_count Int (= 6))) (returns String)
      (do
        (let body (Std.String.join (words rng (~count word_count)) (~sep " ")))
        (++ (capitalize body) ".")))

    (fn sentences (doc "Return several lorem sentences joined by spaces.")
      ((rng (at (local) Rng)) (?count Int (= 3))) (returns String)
      (do
        (let (mut out) (Std.Array.empty))
        (let (mut i) 0)
        (while (< i count)
          (do (set out (Std.Array.push out (sentence rng))) (set i (+ i 1))))
        (Std.String.join out (~sep " "))))

    (fn paragraph (doc "Return a paragraph of lorem sentences.")
      ((rng (at (local) Rng)) (?sentence_count Int (= 4))) (returns String)
      (sentences rng (~count sentence_count)))

    (fn paragraphs (doc "Return several paragraphs separated by blank lines.")
      ((rng (at (local) Rng)) (?count Int (= 3)) (?sentences_each Int (= 4)))
      (returns (Std.Array String))
      (do
        (let (mut out) (Std.Array.empty))
        (let (mut i) 0)
        (while (< i count)
          (do
            (set out
              (Std.Array.push
                out
                (paragraph rng (~sentence_count sentences_each))))
            (set i (+ i 1))))
        out))

    (fn slug (doc "Return a lowercase hyphenated slug of lorem words.")
      ((rng (at (local) Rng)) (?count Int (= 3))) (returns String)
      (Std.String.join (words rng (~count count)) (~sep "-")))

    (test "a lorem paragraph is longer than one sentence"
      (do
        (let rng (seed 31))
        (let one (sentence rng))
        (let many (paragraph rng (~sentence_count 3)))
        (#expect (< (Std.String.byte_len one) (Std.String.byte_len many))))))

  (test "lorem words are deterministic"
    (do
      (let a (seed 99))
      (let b (seed 99))
      (#expect (== (Lorem.word a) (Lorem.word b)))))

  (let letters
    [
      "a"
      "b"
      "c"
      "d"
      "e"
      "f"
      "g"
      "h"
      "i"
      "j"
      "k"
      "l"
      "m"
      "n"
      "o"
      "p"
      "q"
      "r"
      "s"
      "t"
      "u"
      "v"
      "w"
      "x"
      "y"
      "z"
    ])

  (let digits_bank ["0" "1" "2" "3" "4" "5" "6" "7" "8" "9"])

  (let hex_bank
    ["0" "1" "2" "3" "4" "5" "6" "7" "8" "9" "a" "b" "c" "d" "e" "f"])

  (let symbols_bank ["!" "@" "#" "$" "%" "^" "&" "*" "-" "_" "+" "=" "." "~"])

  (fn chance (doc "Return true with the given percentage chance.")
    ((rng (at (local) Rng)) (?percent Int (= 50))) (returns Bool)
    (<= (int rng (~min 1) (~max 100)) percent))

  (fn pick_index (doc "Return a random index in 0..count-1.")
    ((rng (at (local) Rng)) (count Int)) (returns Int)
    (int rng (~min 0) (~max (- count 1))))

  (fn digits (doc "Return a string of random decimal digits.")
    ((rng (at (local) Rng)) (?count Int (= 6))) (returns String)
    (do
      (let (mut out) "")
      (let (mut i) 0)
      (while (< i count)
        (do (set out (++ out (pick rng digits_bank))) (set i (+ i 1))))
      out))

  (fn hex (doc "Return a string of random hexadecimal digits.")
    ((rng (at (local) Rng)) (?count Int (= 8)) (?upper Bool (= false)))
    (returns String)
    (do
      (let (mut out) "")
      (let (mut i) 0)
      (while (< i count)
        (do (set out (++ out (pick rng hex_bank))) (set i (+ i 1))))
      (if upper (Std.String.uppercase out) out)))

  (fn alpha (doc "Return a string of random ASCII letters.")
    ((rng (at (local) Rng)) (?count Int (= 8)) (?upper Bool (= false)))
    (returns String)
    (do
      (let (mut out) "")
      (let (mut i) 0)
      (while (< i count)
        (do (set out (++ out (pick rng letters))) (set i (+ i 1))))
      (if upper (Std.String.uppercase out) out)))

  (fn alphanumeric (doc "Return a string of random letters and digits.")
    ((rng (at (local) Rng)) (?count Int (= 12))) (returns String)
    (do
      (let bank (Std.Array.append letters digits_bank))
      (let (mut out) "")
      (let (mut i) 0)
      (while (< i count)
        (do (set out (++ out (pick rng bank))) (set i (+ i 1))))
      out))

  (fn uuid (doc "Return a random version-4 UUID string.")
    ((rng (at (local) Rng))) (returns String)
    (interpolate
      (hole (hex rng (~count 8)))
      "-"
      (hole (hex rng (~count 4)))
      "-4"
      (hole (hex rng (~count 3)))
      "-"
      (hole (pick rng ["8" "9" "a" "b"]))
      (hole (hex rng (~count 3)))
      "-"
      (hole (hex rng (~count 12)))))

  (fn shuffle (doc "Return a shuffled copy of an array of strings.")
    ((rng (at (local) Rng)) (items (Std.Array String)))
    (returns (Std.Array String))
    (do
      (let (mut remaining) items)
      (let (mut out) (Std.Array.empty))
      (while (> (Std.Array.len remaining) 0)
        (do
          (let i (pick_index rng (Std.Array.len remaining)))
          (set out (Std.Array.push out (Std.Array.at remaining i)))
          (set remaining (Std.Array.remove remaining i))))
      out))

  (fn sample (doc "Return up to `count` random items from an array.")
    ((rng (at (local) Rng)) (items (Std.Array String)) (?count Int (= 1)))
    (returns (Std.Array String))
    (do
      (let pool (shuffle rng items))
      (let n (if (< count (Std.Array.len pool)) count (Std.Array.len pool)))
      (Std.Array.slice pool (~from 0) (~to n))))

  (fn password
    (doc "Return a random password with letters, digits, and symbols.")
    ((rng (at (local) Rng))
      (?length Int (= 12))
      (?include_symbols Bool (= true)))
    (returns String)
    (do
      (let bank
        (if include_symbols
          (Std.Array.append (Std.Array.append letters digits_bank) symbols_bank)
          (Std.Array.append letters digits_bank)))
      (let (mut out) "")
      (let (mut i) 0)
      (while (< i length)
        (do (set out (++ out (pick rng bank))) (set i (+ i 1))))
      out))

  (test "random strings have the requested shape"
    (do
      (let rng (seed 5))
      (#expect (== (Std.String.byte_len (digits rng (~count 7))) 7))
      (#expect (== (Std.String.byte_len (hex rng (~count 9))) 9))
      (#expect (== (Std.String.byte_len (alpha rng (~count 4))) 4))
      (#expect (== (Std.String.byte_len (uuid rng)) 36))))

  (module Person (doc "Names, job titles, and profile details.")
    (let first_names
      [
        "Ada"
        "Grace"
        "Alan"
        "Linus"
        "Margaret"
        "Dennis"
        "Barbara"
        "Ken"
        "Frances"
        "Donald"
        "Radia"
        "Tim"
        "Anita"
        "Vint"
        "Sophie"
        "Niels"
        "Katherine"
        "Edgar"
        "Hedy"
        "Claude"
        "Mary"
        "John"
        "Priya"
        "Mateo"
        "Aiko"
        "Zara"
        "Omar"
        "Lena"
        "Nikolai"
        "Sofia"
      ])

    (let last_names
      [
        "Lovelace"
        "Hopper"
        "Turing"
        "Torvalds"
        "Hamilton"
        "Ritchie"
        "Liskov"
        "Thompson"
        "Allen"
        "Knuth"
        "Perlman"
        "Berners-Lee"
        "Borg"
        "Cerf"
        "Wilson"
        "Bohr"
        "Johnson"
        "Codd"
        "Lamarr"
        "Shannon"
        "Jackson"
        "Smith"
        "Patel"
        "Garcia"
        "Tanaka"
        "Khan"
        "Hassan"
        "Schmidt"
        "Petrov"
        "Rossi"
      ])

    (let prefixes ["Dr." "Prof." "Mr." "Ms." "Mx." "Eng."])
    (let suffixes ["Jr." "Sr." "II" "III" "PhD" "MD" "MBA"])
    (let genders ["Female" "Male" "Non-binary" "Agender" "Bigender"])

    (let job_titles
      [
        "Software Engineer"
        "Staff Engineer"
        "Engineering Manager"
        "Data Scientist"
        "Product Designer"
        "Product Manager"
        "Site Reliability Engineer"
        "Security Engineer"
        "Technical Writer"
        "Research Scientist"
        "Compiler Engineer"
        "Platform Architect"
        "Database Administrator"
        "Developer Advocate"
        "QA Engineer"
        "Engineering Director"
        "Systems Analyst"
        "Solutions Architect"
      ])

    (fn first_name (doc "Return a first name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng first_names))

    (fn last_name (doc "Return a last name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng last_names))

    (fn full_name (doc "Return a first and last name pair.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate (hole (first_name rng)) " " (hole (last_name rng))))

    (fn prefix (doc "Return an honorific prefix.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng prefixes))

    (fn suffix (doc "Return a name suffix.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng suffixes))

    (fn gender (doc "Return a gender label.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng genders))

    (fn job_title (doc "Return a job title.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng job_titles))

    (fn age (doc "Return an age in the given inclusive range.")
      ((rng (at (local) Rng)) (?min Int (= 18)) (?max Int (= 80))) (returns Int)
      (::int rng (~min min) (~max max)))

    (fn initials (doc "Return a first and last initial, such as `A.L.`.")
      ((rng (at (local) Rng))) (returns String)
      (do
        (let first (first_name rng))
        (let last (last_name rng))
        (let first_ch
          (Std.Char.to_string (Std.Array.at (Std.String.chars first) 0)))
        (let last_ch
          (Std.Char.to_string (Std.Array.at (Std.String.chars last) 0)))
        (interpolate
          (hole (Std.String.uppercase first_ch))
          "."
          (hole (Std.String.uppercase last_ch))
          ".")))

    (fn bio (doc "Return a short biography sentence.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (full_name rng))
        " is a "
        (hole (job_title rng))
        ". "
        (hole (::Lorem.sentence rng (~word_count 8))))))

  (test "person names combine two non-empty parts"
    (do
      (let rng (seed 11))
      (let name (Person.full_name rng))
      (#expect (> (Std.String.byte_len name) 2))
      (#expect (Std.String.contains name (~needle " ")))))

  (module Location (doc "Cities, countries, streets, and coordinates.")
    (let cities
      [
        "Springfield"
        "Riverton"
        "Fairview"
        "Franklin"
        "Greenville"
        "Clinton"
        "Georgetown"
        "Salem"
        "Madison"
        "Ashland"
        "Burlington"
        "Manchester"
        "Oxford"
        "Clayton"
        "Dayton"
        "Hudson"
        "Milton"
        "Newport"
        "Oakland"
        "Riverside"
        "Kingston"
        "Marion"
        "Auburn"
        "Bristol"
        "Centerville"
        "Dover"
        "Everett"
        "Lexington"
        "Plymouth"
        "Richmond"
      ])

    (let countries
      [
        "Australia"
        "Brazil"
        "Canada"
        "Chile"
        "Denmark"
        "Egypt"
        "Finland"
        "France"
        "Germany"
        "Ghana"
        "Greece"
        "Iceland"
        "India"
        "Indonesia"
        "Ireland"
        "Italy"
        "Japan"
        "Kenya"
        "Mexico"
        "Morocco"
        "Netherlands"
        "New Zealand"
        "Norway"
        "Peru"
        "Poland"
        "Portugal"
        "Singapore"
        "South Africa"
        "Spain"
        "Sweden"
        "Switzerland"
        "Thailand"
        "Turkey"
        "United Kingdom"
        "United States"
        "Vietnam"
      ])

    (let country_codes
      [
        "AU"
        "BR"
        "CA"
        "CL"
        "DK"
        "EG"
        "FI"
        "FR"
        "DE"
        "GH"
        "GR"
        "IS"
        "IN"
        "ID"
        "IE"
        "IT"
        "JP"
        "KE"
        "MX"
        "MA"
        "NL"
        "NZ"
        "NO"
        "PE"
        "PL"
        "PT"
        "SG"
        "ZA"
        "ES"
        "SE"
        "CH"
        "TH"
        "TR"
        "GB"
        "US"
        "VN"
      ])

    (let states
      [
        "California"
        "New York"
        "Texas"
        "Florida"
        "Washington"
        "Oregon"
        "Colorado"
        "Arizona"
        "Massachusetts"
        "Illinois"
        "Ohio"
        "Georgia"
        "North Carolina"
        "Virginia"
        "Michigan"
        "Minnesota"
        "Nevada"
        "Utah"
        "Tennessee"
        "Missouri"
      ])

    (let street_names
      [
        "Maple"
        "Oak"
        "Pine"
        "Cedar"
        "Elm"
        "Willow"
        "Birch"
        "Chestnut"
        "Spruce"
        "Ash"
        "Lake"
        "Hill"
        "River"
        "Forest"
        "Meadow"
        "Sunset"
        "Highland"
        "Valley"
        "Park"
        "Main"
        "Market"
        "Church"
        "School"
        "Mill"
        "Bridge"
        "Spring"
        "Washington"
        "Lincoln"
        "Jefferson"
        "Franklin"
      ])

    (let street_suffixes
      [
        "Street"
        "Avenue"
        "Road"
        "Boulevard"
        "Lane"
        "Drive"
        "Court"
        "Place"
        "Way"
        "Terrace"
      ])

    (let secondary_suffixes ["Apt." "Suite" "Unit" "Floor" "Room"])

    (fn city (doc "Return a city name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng cities))

    (fn country (doc "Return a country name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng countries))

    (fn country_code (doc "Return a two-letter country code.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng country_codes))

    (fn state (doc "Return a state or region name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng states))

    (fn street_name (doc "Return a street name without its suffix.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng street_names))

    (fn street_suffix (doc "Return a street suffix such as Avenue.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng street_suffixes))

    (fn building_number (doc "Return a building number as a string.")
      ((rng (at (local) Rng))) (returns String)
      (Std.Int.to_string (::int rng (~min 1) (~max 9999))))

    (fn zip_code (doc "Return a five-digit postal code.")
      ((rng (at (local) Rng))) (returns String)
      (::digits rng (~count 5)))

    (fn street (doc "Return a full street line.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (building_number rng))
        " "
        (hole (street_name rng))
        " "
        (hole (street_suffix rng))))

    (fn secondary_address (doc "Return an apartment or suite line.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::pick rng secondary_suffixes))
        " "
        (hole (Std.Int.to_string (::int rng (~min 1) (~max 999))))))

    (fn address (doc "Return a full postal address.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (street rng))
        ", "
        (hole (city rng))
        ", "
        (hole (state rng))
        " "
        (hole (zip_code rng))
        ", "
        (hole (country rng))))

    (fn latitude (doc "Return a latitude in degrees.") ((rng (at (local) Rng)))
      (returns Std.Float)
      (::float rng (~min -90.0) (~max 90.0)))

    (fn longitude (doc "Return a longitude in degrees.")
      ((rng (at (local) Rng))) (returns Std.Float)
      (::float rng (~min -180.0) (~max 180.0))))

  (test "an address contains a street, city, and country"
    (do
      (let rng (seed 21))
      (let place (Location.address rng))
      (#expect (Std.String.contains place (~needle ",")))
      (#expect (> (Std.String.byte_len place) 10))))

  (module Internet
    (doc "Usernames, email, domains, addresses, and user agents.")
    (let tlds ["com" "net" "org" "io" "dev" "co" "app" "xyz" "info" "biz"])

    (let domain_words
      [
        "labs"
        "systems"
        "works"
        "studio"
        "digital"
        "cloud"
        "soft"
        "byte"
        "data"
        "logic"
      ])

    (let platforms
      [
        "X11; Linux x86_64"
        "Macintosh; Intel Mac OS X 10_15_7"
        "Windows NT 10.0; Win64; x64"
        "iPhone; CPU iPhone OS 18_0 like Mac OS X"
        "Linux; Android 15"
      ])

    (let browsers
      ["Firefox/128.0" "Chrome/128.0.0.0" "Safari/605.1.15" "Edg/128.0.0.0"])

    (fn first_initial
      (doc "Return a lowercase first initial of a person's first name.")
      ((rng (at (local) Rng))) (returns String)
      (do
        (let name (::Person.first_name rng))
        (let ch (Std.Array.at (Std.String.chars name) 0))
        (Std.String.lowercase (Std.Char.to_string ch))))

    (fn username (doc "Return a username built from a name.")
      ((rng (at (local) Rng))) (returns String)
      (do
        (let last
          (Std.String.replace
            (Std.String.lowercase (::Person.last_name rng))
            (~from "-")
            (~to "")))
        (interpolate
          (hole (first_initial rng))
          (hole last)
          (hole (::digits rng (~count 2))))))

    (fn domain (doc "Return a domain name such as `lovelace-labs.io`.")
      ((rng (at (local) Rng))) (returns String)
      (do
        (let base (Std.String.lowercase (::Person.last_name rng)))
        (let word (::pick rng domain_words))
        (let tld (::pick rng tlds))
        (interpolate (hole base) "-" (hole word) "." (hole tld))))

    (fn email (doc "Return an email address.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate (hole (username rng)) "@" (hole (domain rng))))

    (fn url (doc "Return an https URL.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        "https://www."
        (hole (domain rng))
        "/"
        (hole (::Lorem.slug rng))))

    (fn ipv4 (doc "Return a dotted IPv4 address.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        "."
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        "."
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        "."
        (hole (Std.Int.to_string (::int rng (~min 1) (~max 254))))))

    (fn ipv6 (doc "Return a compressed-looking IPv6 address.")
      ((rng (at (local) Rng))) (returns String)
      (Std.String.join
        (Std.Array.map
          (Std.Array.repeat "0000" (~count 8))
          (~f (fn (_) (::hex rng (~count 4)))))
        (~sep ":")))

    (fn mac (doc "Return an uppercase MAC address.") ((rng (at (local) Rng)))
      (returns String)
      (Std.String.join
        (Std.Array.map
          (Std.Array.repeat "00" (~count 6))
          (~f (fn (_) (::hex rng (~count 2) (~upper true)))))
        (~sep ":")))

    (fn port (doc "Return a port number in the dynamic range.")
      ((rng (at (local) Rng))) (returns Int)
      (::int rng (~min 1024) (~max 65535)))

    (fn user_agent (doc "Return a browser user-agent header.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        "Mozilla/5.0 ("
        (hole (::pick rng platforms))
        ") "
        (hole (::pick rng browsers)))))

  (test "internet values look like addresses"
    (do
      (let rng (seed 41))
      (let mail (Internet.email rng))
      (#expect (Std.String.contains mail (~needle "@")))
      (#expect (Std.String.contains mail (~needle ".")))))

  (module Company (doc "Company names, industries, and business phrases.")
    (let suffixes
      [
        "Inc"
        "LLC"
        "Ltd"
        "Group"
        "Systems"
        "Labs"
        "Partners"
        "Technologies"
        "Solutions"
        "Holdings"
      ])

    (let industries
      [
        "Software"
        "Cloud Computing"
        "Cybersecurity"
        "Fintech"
        "Healthcare"
        "Education"
        "Logistics"
        "Manufacturing"
        "Retail"
        "Media"
        "Renewable Energy"
        "Biotechnology"
        "Aerospace"
        "Telecommunications"
        "Hospitality"
      ])

    (let adjectives
      [
        "Adaptive"
        "Advanced"
        "Automated"
        "Distributed"
        "Dynamic"
        "Enterprise"
        "Integrated"
        "Intelligent"
        "Modular"
        "Optimized"
        "Scalable"
        "Secure"
        "Sustainable"
        "Virtual"
        "Zero-touch"
      ])

    (let nouns
      [
        "architecture"
        "bandwidth"
        "capability"
        "framework"
        "infrastructure"
        "interface"
        "model"
        "platform"
        "protocol"
        "service"
        "solution"
        "system"
        "throughput"
        "toolkit"
        "workflow"
      ])

    (let verbs
      [
        "aggregate"
        "architect"
        "benchmark"
        "deploy"
        "enable"
        "evolve"
        "generate"
        "integrate"
        "leverage"
        "optimize"
        "orchestrate"
        "revolutionize"
        "streamline"
        "synthesize"
        "transform"
      ])

    (let buzz_nouns
      [
        "applications"
        "communities"
        "e-commerce"
        "experiences"
        "markets"
        "metrics"
        "networks"
        "paradigms"
        "platforms"
        "relationships"
        "schemas"
        "supply-chains"
        "systems"
        "users"
        "workflows"
      ])

    (fn suffix (doc "Return a company suffix.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng suffixes))

    (fn industry (doc "Return an industry name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng industries))

    (fn company_name (doc "Return a plausible company name.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::Person.last_name rng))
        " "
        (hole (::Person.last_name rng))
        " "
        (hole (suffix rng))))

    (fn catch_phrase (doc "Return a marketing catch phrase.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::pick rng adjectives))
        " "
        (hole (::pick rng nouns))
        " "
        (hole (::pick rng nouns))))

    (fn buzz_phrase (doc "Return a corporate buzz phrase.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::pick rng verbs))
        " "
        (hole (::pick rng adjectives))
        " "
        (hole (::pick rng buzz_nouns)))))

  (module Commerce (doc "Products, prices, departments, and SKUs.")
    (let departments
      [
        "Books"
        "Computers"
        "Electronics"
        "Garden"
        "Grocery"
        "Health"
        "Home"
        "Industrial"
        "Jewelry"
        "Kids"
        "Music"
        "Outdoors"
        "Shoes"
        "Sports"
        "Tools"
        "Toys"
      ])

    (let materials
      [
        "Aluminum"
        "Bamboo"
        "Cotton"
        "Glass"
        "Granite"
        "Leather"
        "Marble"
        "Plastic"
        "Rubber"
        "Steel"
        "Titanium"
        "Wood"
        "Wool"
      ])

    (let adjectives
      [
        "Awesome"
        "Ergonomic"
        "Fantastic"
        "Gorgeous"
        "Handcrafted"
        "Intelligent"
        "Practical"
        "Refined"
        "Rustic"
        "Sleek"
        "Small"
        "Sleek"
        "Durable"
        "Compact"
        "Premium"
      ])

    (let products
      [
        "Chair"
        "Keyboard"
        "Mouse"
        "Monitor"
        "Lamp"
        "Desk"
        "Backpack"
        "Bottle"
        "Watch"
        "Headphones"
        "Speaker"
        "Camera"
        "Shoes"
        "Jacket"
        "Sofa"
        "Table"
        "Phone"
        "Tablet"
        "Notebook"
        "Pen"
      ])

    (fn department (doc "Return a store department.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng departments))

    (fn product_name (doc "Return a product name.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (::pick rng adjectives))
        " "
        (hole (::pick rng materials))
        " "
        (hole (::pick rng products))))

    (fn price (doc "Return a price string in dollars and cents.")
      ((rng (at (local) Rng))
        (?min_cents Int (= 100))
        (?max_cents Int (= 100000)))
      (returns String)
      (do
        (let cents (::int rng (~min min_cents) (~max max_cents)))
        (let dollars (Std.Int.divide cents 100))
        (let rest (Std.Int.modulo cents 100))
        (let rest_text
          (Std.String.pad_start
            (Std.Int.to_string rest)
            (~width 2)
            (~fill '0')))
        (interpolate
          "$"
          (hole (Std.Int.to_string dollars))
          "."
          (hole rest_text))))

    (fn sku (doc "Return a stock-keeping unit code.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (::alpha rng (~count 3) (~upper true)))
        "-"
        (hole (::digits rng (~count 6)))))

    (fn product_description (doc "Return a short product description.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::Lorem.sentence rng (~word_count 9)))
        " "
        (hole (::Lorem.sentence rng (~word_count 6))))))

  (test "company and commerce values are populated"
    (do
      (let rng (seed 51))
      (let name (Company.company_name rng))
      (let price (Commerce.price rng (~min_cents 100) (~max_cents 100)))
      (#expect (> (Std.String.byte_len name) 5))
      (#expect (== price "$1.00"))))

  (module Number (doc "Numeric helpers layered over the seeded generator.")
    (let octal_bank ["0" "1" "2" "3" "4" "5" "6" "7"])
    (let binary_bank ["0" "1"])

    (fn int (doc "Return an integer between `min` and `max` inclusive.")
      ((rng (at (local) Rng)) (?min Int (= 0)) (?max Int (= 100))) (returns Int)
      (::int rng (~min min) (~max max)))

    (fn float (doc "Return a float between `min` and `max`.")
      ((rng (at (local) Rng)) (?min Std.Float (= 0.0)) (?max Std.Float (= 1.0)))
      (returns Std.Float)
      (::float rng (~min min) (~max max)))

    (fn bool (doc "Return a random boolean.") ((rng (at (local) Rng)))
      (returns Bool)
      (::bool rng))

    (fn digit (doc "Return one decimal digit as a string.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng digits_bank))

    (fn hex (doc "Return random hexadecimal digits.")
      ((rng (at (local) Rng)) (?count Int (= 8))) (returns String)
      (::hex rng (~count count)))

    (fn binary (doc "Return a binary string of the requested length.")
      ((rng (at (local) Rng)) (?count Int (= 8))) (returns String)
      (do
        (let (mut out) "")
        (let (mut i) 0)
        (while (< i count)
          (do (set out (++ out (::pick rng binary_bank))) (set i (+ i 1))))
        out))

    (fn octal (doc "Return an octal string of the requested length.")
      ((rng (at (local) Rng)) (?count Int (= 6))) (returns String)
      (do
        (let (mut out) "")
        (let (mut i) 0)
        (while (< i count)
          (do (set out (++ out (::pick rng octal_bank))) (set i (+ i 1))))
        out)))

  (module Date (doc "Calendar dates, times, and time zones.")
    (let months
      [
        "January"
        "February"
        "March"
        "April"
        "May"
        "June"
        "July"
        "August"
        "September"
        "October"
        "November"
        "December"
      ])

    (let weekdays
      ["Monday" "Tuesday" "Wednesday" "Thursday" "Friday" "Saturday" "Sunday"])

    (let timezones
      [
        "America/New_York"
        "America/Chicago"
        "America/Denver"
        "America/Los_Angeles"
        "Europe/London"
        "Europe/Paris"
        "Europe/Berlin"
        "Asia/Tokyo"
        "Asia/Singapore"
        "Australia/Sydney"
        "Africa/Nairobi"
        "UTC"
      ])

    (fn month (doc "Return a month name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng months))

    (fn weekday (doc "Return a weekday name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng weekdays))

    (fn timezone (doc "Return an IANA time zone name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng timezones))

    (fn year (doc "Return a year in the given inclusive range.")
      ((rng (at (local) Rng)) (?min Int (= 1970)) (?max Int (= 2035)))
      (returns Int)
      (::int rng (~min min) (~max max)))

    (fn month_number (doc "Return a zero-padded month number.")
      ((rng (at (local) Rng))) (returns String)
      (Std.String.pad_start
        (Std.Int.to_string (::int rng (~min 1) (~max 12)))
        (~width 2)
        (~fill '0')))

    (fn day (doc "Return a zero-padded day of the month.")
      ((rng (at (local) Rng))) (returns String)
      (Std.String.pad_start
        (Std.Int.to_string (::int rng (~min 1) (~max 28)))
        (~width 2)
        (~fill '0')))

    (fn date (doc "Return an ISO calendar date, `YYYY-MM-DD`.")
      ((rng (at (local) Rng)) (?min_year Int (= 1970)) (?max_year Int (= 2035)))
      (returns String)
      (interpolate
        (hole (Std.Int.to_string (year rng (~min min_year) (~max max_year))))
        "-"
        (hole (month_number rng))
        "-"
        (hole (day rng))))

    (fn time (doc "Return a 24-hour time, `HH:MM:SS`.") ((rng (at (local) Rng)))
      (returns String)
      (do
        (let hour
          (Std.String.pad_start
            (Std.Int.to_string (::int rng (~min 0) (~max 23)))
            (~width 2)
            (~fill '0')))
        (let minute
          (Std.String.pad_start
            (Std.Int.to_string (::int rng (~min 0) (~max 59)))
            (~width 2)
            (~fill '0')))
        (let second
          (Std.String.pad_start
            (Std.Int.to_string (::int rng (~min 0) (~max 59)))
            (~width 2)
            (~fill '0')))
        (interpolate (hole hour) ":" (hole minute) ":" (hole second))))

    (fn datetime (doc "Return an ISO-like date and time.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate (hole (date rng)) "T" (hole (time rng)) "Z")))

  (test "dates and numbers have stable shapes"
    (do
      (let rng (seed 61))
      (#expect (== (Std.String.byte_len (Date.date rng)) 10))
      (#expect (== (Std.String.byte_len (Date.time rng)) 8))
      (#expect (== (Std.String.byte_len (Number.binary rng (~count 6))) 6))))

  (module Color (doc "Colors in hex, RGB, and HSL notation.")
    (let names
      [
        "Amber"
        "Azure"
        "Beige"
        "Black"
        "Blue"
        "Bronze"
        "Brown"
        "Coral"
        "Crimson"
        "Cyan"
        "Emerald"
        "Gold"
        "Gray"
        "Green"
        "Indigo"
        "Ivory"
        "Lavender"
        "Lime"
        "Magenta"
        "Maroon"
        "Navy"
        "Olive"
        "Orange"
        "Pink"
        "Plum"
        "Purple"
        "Red"
        "Rose"
        "Ruby"
        "Sapphire"
        "Silver"
        "Teal"
        "Turquoise"
        "Violet"
        "White"
        "Yellow"
      ])

    (fn name (doc "Return a color name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng names))

    (fn hue (doc "Return a hue in degrees.") ((rng (at (local) Rng)))
      (returns Int)
      (::int rng (~min 0) (~max 359)))

    (fn saturation (doc "Return a saturation percentage.")
      ((rng (at (local) Rng))) (returns Int)
      (::int rng (~min 20) (~max 100)))

    (fn lightness (doc "Return a lightness percentage.")
      ((rng (at (local) Rng))) (returns Int)
      (::int rng (~min 20) (~max 85)))

    (fn hex (doc "Return a lowercase CSS hex color.") ((rng (at (local) Rng)))
      (returns String)
      (++ "#" (::hex rng (~count 6))))

    (fn rgb (doc "Return a CSS rgb() color.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        "rgb("
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        ", "
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        ", "
        (hole (Std.Int.to_string (::int rng (~min 0) (~max 255))))
        ")"))

    (fn hsl (doc "Return a CSS hsl() color.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        "hsl("
        (hole (Std.Int.to_string (hue rng)))
        ", "
        (hole (Std.Int.to_string (saturation rng)))
        "%, "
        (hole (Std.Int.to_string (lightness rng)))
        "%)")))

  (module Hacker (doc "Hacker-speak verbs, nouns, and phrases.")
    (let verbs
      [
        "back up"
        "bypass"
        "compress"
        "connect"
        "copy"
        "generate"
        "hack"
        "index"
        "navigate"
        "override"
        "parse"
        "program"
        "quantify"
        "reboot"
        "synthesize"
        "transmit"
      ])

    (let adjectives
      [
        "auxiliary"
        "back-end"
        "cross-platform"
        "digital"
        "haptic"
        "multi-byte"
        "neural"
        "open-source"
        "optical"
        "primary"
        "redundant"
        "solid state"
        "virtual"
        "wireless"
      ])

    (let nouns
      [
        "array"
        "bandwidth"
        "bus"
        "capacitor"
        "card"
        "circuit"
        "driver"
        "feed"
        "firewall"
        "hard drive"
        "interface"
        "matrix"
        "microchip"
        "monitor"
        "panel"
        "pixel"
        "port"
        "protocol"
        "sensor"
        "system"
        "transmitter"
      ])

    (let abbreviations
      [
        "ADP"
        "AGP"
        "AI"
        "ASCII"
        "CSS"
        "DNS"
        "GB"
        "HDD"
        "HTTP"
        "JSON"
        "PCI"
        "RAM"
        "SSL"
        "TCP"
        "USB"
        "UTF8"
      ])

    (let ing_verbs
      [
        "backing up"
        "bypassing"
        "compressing"
        "connecting"
        "copying"
        "generating"
        "hacking"
        "indexing"
        "navigating"
        "overriding"
        "parsing"
        "programming"
        "quantifying"
        "rebooting"
        "synthesizing"
        "transmitting"
      ])

    (fn verb (doc "Return a hacker verb.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng verbs))

    (fn adjective (doc "Return a hacker adjective.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng adjectives))

    (fn noun (doc "Return a hacker noun.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng nouns))

    (fn abbreviation (doc "Return a technical abbreviation.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng abbreviations))

    (fn ing_verb (doc "Return a present-participle hacker verb.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng ing_verbs))

    (fn phrase (doc "Return a hacker phrase.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (verb rng))
        " the "
        (hole (adjective rng))
        " "
        (hole (noun rng)))))

  (test "colors and hacker phrases have stable formats"
    (do
      (let rng (seed 71))
      (#expect (== (Std.String.byte_len (Color.hex rng)) 7))
      (#expect (Std.String.starts_with (Color.rgb rng) (~prefix "rgb(")))
      (#expect (Std.String.contains (Hacker.phrase rng) (~needle " the ")))))

  (module Food (doc "Dishes, ingredients, cuisines, and restaurants.")
    (let dishes
      [
        "Pad Thai"
        "Ramen"
        "Tacos al Pastor"
        "Margherita Pizza"
        "Butter Chicken"
        "Pho"
        "Paella"
        "Falafel Wrap"
        "Beef Bourguignon"
        "Sushi Platter"
        "Shakshuka"
        "Bibimbap"
        "Gnocchi"
        "Jollof Rice"
        "Banh Mi"
        "Pierogi"
        "Moussaka"
        "Poutine"
        "Ceviche"
        "Goulash"
      ])

    (let ingredients
      [
        "basil"
        "chickpeas"
        "coconut milk"
        "garlic"
        "ginger"
        "lime"
        "mushrooms"
        "olive oil"
        "paprika"
        "peanuts"
        "rice"
        "sesame"
        "soy sauce"
        "spinach"
        "tomatoes"
        "turmeric"
        "yogurt"
        "chili"
        "coriander"
        "lemon"
      ])

    (let cuisines
      [
        "Italian"
        "Japanese"
        "Mexican"
        "Indian"
        "Thai"
        "Vietnamese"
        "Spanish"
        "Middle Eastern"
        "French"
        "Korean"
        "Greek"
        "West African"
        "Polish"
        "Peruvian"
        "Hungarian"
      ])

    (let restaurant_adjectives
      [
        "Blue"
        "Copper"
        "Golden"
        "Green"
        "Hidden"
        "Little"
        "Lucky"
        "Old"
        "Red"
        "Rustic"
        "Silver"
        "Sunny"
        "Velvet"
        "Wild"
      ])

    (fn dish (doc "Return a dish name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng dishes))

    (fn ingredient (doc "Return an ingredient name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng ingredients))

    (fn cuisine (doc "Return a cuisine name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng cuisines))

    (fn restaurant (doc "Return a restaurant name.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        "The "
        (hole (::pick rng restaurant_adjectives))
        " "
        (hole (cuisine rng))
        " Kitchen"))

    (fn description (doc "Return a one-line menu description.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (dish rng))
        " with "
        (hole (ingredient rng))
        " and "
        (hole (ingredient rng))
        ".")))

  (module Book (doc "Book titles, authors, genres, and ISBNs.")
    (let genres
      [
        "Fantasy"
        "Science Fiction"
        "Mystery"
        "Thriller"
        "Romance"
        "Historical Fiction"
        "Literary Fiction"
        "Horror"
        "Biography"
        "Memoir"
        "Poetry"
        "Philosophy"
        "Business"
        "Technology"
        "Travel"
      ])

    (let adjectives
      [
        "Ancient"
        "Broken"
        "Crimson"
        "Distant"
        "Electric"
        "Frozen"
        "Hidden"
        "Last"
        "Luminous"
        "Quiet"
        "Secret"
        "Silent"
        "Stolen"
        "Unwritten"
        "Wild"
      ])

    (let nouns
      [
        "Empire"
        "Garden"
        "Kingdom"
        "Library"
        "Machine"
        "Mountain"
        "Ocean"
        "Orchard"
        "Palace"
        "River"
        "Road"
        "Shadow"
        "Signal"
        "Storm"
        "Tower"
        "Valley"
        "Voyage"
      ])

    (fn title (doc "Return a book title.") ((rng (at (local) Rng)))
      (returns String)
      (match (::int rng (~min 0) (~max 2))
        (0
          (interpolate
            "The "
            (hole (::pick rng adjectives))
            " "
            (hole (::pick rng nouns))))
        (1
          (interpolate
            (hole (::pick rng nouns))
            " and "
            (hole (::pick rng nouns))))
        (2
          (interpolate
            (hole (::pick rng adjectives))
            " "
            (hole (::pick rng nouns))
            " of "
            (hole (::pick rng nouns))))
        (_ "Untitled")))

    (fn author (doc "Return an author name.") ((rng (at (local) Rng)))
      (returns String)
      (::Person.full_name rng))

    (fn genre (doc "Return a book genre.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng genres))

    (fn publisher (doc "Return a publisher name.") ((rng (at (local) Rng)))
      (returns String)
      (::Company.company_name rng))

    (fn isbn (doc "Return an ISBN-13-style code.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        "978-"
        (hole (::digits rng (~count 1)))
        "-"
        (hole (::digits rng (~count 4)))
        "-"
        (hole (::digits rng (~count 4)))
        "-"
        (hole (::digits rng (~count 1))))))

  (test "food and book values are populated"
    (do
      (let rng (seed 81))
      (#expect (Std.String.contains (Food.description rng) (~needle " with ")))
      (#expect (Std.String.starts_with (Book.isbn rng) (~prefix "978-")))))

  (module Vehicle (doc "Vehicle makes, models, VINs, and plates.")
    (let manufacturers
      [
        "Audi"
        "BMW"
        "BYD"
        "Chevrolet"
        "Ford"
        "Honda"
        "Hyundai"
        "Kia"
        "Lexus"
        "Mazda"
        "Mercedes-Benz"
        "Nissan"
        "Polestar"
        "Renault"
        "Rivian"
        "Subaru"
        "Tesla"
        "Toyota"
        "Volkswagen"
        "Volvo"
      ])

    (let models
      [
        "Accord"
        "Camry"
        "Civic"
        "Corolla"
        "Crosstrek"
        "Elantra"
        "F-150"
        "Golf"
        "Ioniq"
        "Leaf"
        "Model 3"
        "Model Y"
        "Mustang"
        "Outback"
        "Prius"
        "Rav4"
        "Rogue"
        "Sierra"
        "Tucson"
        "Wrangler"
      ])

    (let body_types
      [
        "Sedan"
        "SUV"
        "Hatchback"
        "Pickup"
        "Coupe"
        "Convertible"
        "Minivan"
        "Wagon"
        "Crossover"
        "Van"
      ])

    (let fuels
      ["Gasoline" "Diesel" "Electric" "Hybrid" "Plug-in Hybrid" "Hydrogen"])

    (fn manufacturer (doc "Return a vehicle manufacturer.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng manufacturers))

    (fn model (doc "Return a vehicle model.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng models))

    (fn vehicle_type (doc "Return a vehicle body type.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng body_types))

    (fn fuel (doc "Return a fuel type.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng fuels))

    (fn vin (doc "Return a 17-character vehicle identification number.")
      ((rng (at (local) Rng))) (returns String)
      (|> (::alphanumeric rng (~count 17)) Std.String.uppercase))

    (fn license_plate (doc "Return a simple license plate.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::alpha rng (~count 3) (~upper true)))
        "-"
        (hole (::digits rng (~count 3)))))

    (fn vehicle (doc "Return a vehicle description.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (manufacturer rng))
        " "
        (hole (model rng))
        " ("
        (hole (vehicle_type rng))
        ", "
        (hole (fuel rng))
        ")")))

  (module Animal (doc "Animal types, breeds, pet names, and sounds.")
    (let animal_types
      [
        "Cat"
        "Dog"
        "Horse"
        "Rabbit"
        "Parrot"
        "Hamster"
        "Ferret"
        "Turtle"
        "Lizard"
        "Fish"
        "Goat"
        "Sheep"
        "Cow"
        "Pig"
        "Chicken"
        "Duck"
      ])

    (let pet_names
      [
        "Bella"
        "Max"
        "Luna"
        "Charlie"
        "Daisy"
        "Rocky"
        "Milo"
        "Sadie"
        "Oscar"
        "Ruby"
        "Leo"
        "Nala"
        "Finn"
        "Zoe"
        "Pepper"
        "Simba"
      ])

    (let breeds
      [
        "Labrador"
        "Beagle"
        "Poodle"
        "Tabby"
        "Siamese"
        "Maine Coon"
        "Retriever"
        "Terrier"
        "Shepherd"
        "Persian"
        "Bengal"
        "Corgi"
        "Sphynx"
        "Bulldog"
        "Shiba Inu"
        "Ragdoll"
      ])

    (let sounds
      [
        "meow"
        "woof"
        "neigh"
        "squeak"
        "squawk"
        "moo"
        "baa"
        "oink"
        "cluck"
        "quack"
        "chirp"
        "hiss"
      ])

    (fn animal_type (doc "Return an animal type.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng animal_types))

    (fn pet_name (doc "Return a pet name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng pet_names))

    (fn breed (doc "Return an animal breed.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng breeds))

    (fn sound (doc "Return an animal sound.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng sounds))

    (fn animal (doc "Return a one-line animal description.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        "A "
        (hole (breed rng))
        " "
        (hole (animal_type rng))
        " named "
        (hole (pet_name rng))
        " says "
        (hole (sound rng))
        ".")))

  (module Finance (doc "Accounts, cards, currencies, and transactions.")
    (let currency_codes
      ["USD" "EUR" "GBP" "JPY" "CAD" "AUD" "CHF" "CNY" "INR" "BRL" "SEK" "NOK"])

    (let currency_names
      [
        "US Dollar"
        "Euro"
        "Pound Sterling"
        "Japanese Yen"
        "Canadian Dollar"
        "Australian Dollar"
        "Swiss Franc"
        "Chinese Yuan"
        "Indian Rupee"
        "Brazilian Real"
        "Swedish Krona"
        "Norwegian Krone"
      ])

    (let transaction_types
      ["deposit" "withdrawal" "transfer" "payment" "refund" "invoice"])

    (fn currency (doc "Return a currency code.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng currency_codes))

    (fn currency_name (doc "Return a currency name.") ((rng (at (local) Rng)))
      (returns String)
      (::pick rng currency_names))

    (fn account_name (doc "Return a person or company account name.")
      ((rng (at (local) Rng))) (returns String)
      (if (::bool rng) (::Person.full_name rng) (::Company.company_name rng)))

    (fn account_number (doc "Return a ten-digit account number.")
      ((rng (at (local) Rng))) (returns String)
      (::digits rng (~count 10)))

    (fn routing_number (doc "Return a nine-digit routing number.")
      ((rng (at (local) Rng))) (returns String)
      (::digits rng (~count 9)))

    (fn amount (doc "Return a currency amount string.") ((rng (at (local) Rng)))
      (returns String)
      (::Commerce.price rng (~min_cents 100) (~max_cents 500000)))

    (fn transaction_type (doc "Return a transaction type.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng transaction_types))

    (fn credit_card (doc "Return a 16-digit card number in groups of four.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::digits rng (~count 4)))
        " "
        (hole (::digits rng (~count 4)))
        " "
        (hole (::digits rng (~count 4)))
        " "
        (hole (::digits rng (~count 4)))))

    (fn iban (doc "Return a made-up IBAN-style identifier.")
      ((rng (at (local) Rng))) (returns String)
      (interpolate
        (hole (::alpha rng (~count 2) (~upper true)))
        (hole (::digits rng (~count 18)))))

    (fn bitcoin_address (doc "Return a made-up Bitcoin-style address.")
      ((rng (at (local) Rng))) (returns String)
      (++ "1" (::alphanumeric rng (~count 33)))))

  (test "vehicles, animals, and finance values are populated"
    (do
      (let rng (seed 91))
      (#expect (== (Std.String.byte_len (Vehicle.vin rng)) 17))
      (#expect (Std.String.contains (Animal.animal rng) (~needle " says ")))
      (#expect (== (Std.String.byte_len (Finance.account_number rng)) 10))))

  (module Phone (doc "Phone numbers, extensions, and device identifiers.")
    (let country_codes
      [
        "+1"
        "+33"
        "+34"
        "+39"
        "+44"
        "+49"
        "+52"
        "+55"
        "+61"
        "+64"
        "+81"
        "+82"
        "+86"
        "+91"
        "+351"
        "+358"
      ])

    (fn country_code (doc "Return a phone country code.")
      ((rng (at (local) Rng))) (returns String)
      (::pick rng country_codes))

    (fn number (doc "Return a formatted phone number.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate
        (hole (country_code rng))
        " ("
        (hole (::digits rng (~count 3)))
        ") "
        (hole (::digits rng (~count 3)))
        "-"
        (hole (::digits rng (~count 4)))))

    (fn extension (doc "Return a three-digit extension.")
      ((rng (at (local) Rng))) (returns String)
      (::digits rng (~count 3)))

    (fn imei (doc "Return a 15-digit device identifier.")
      ((rng (at (local) Rng))) (returns String)
      (::digits rng (~count 15)))

    (fn masked (doc "Return a masked phone number.") ((rng (at (local) Rng)))
      (returns String)
      (interpolate "(***) ***-" (hole (::digits rng (~count 4))))))

  (type FakePerson (doc "A bundle of common person fields.")
    (record
      (.first_name String)
      (.last_name String)
      (.full_name String)
      (.job_title String)
      (.age Int)
      (.gender String)
      (.email String)
      (.phone String)
      (.city String)
      (.country String)
      (.company String)
      (.uuid String)))

  (type FakeAddress (doc "A bundle of structured address fields.")
    (record
      (.street String)
      (.city String)
      (.state String)
      (.zip_code String)
      (.country String)
      (.latitude Std.Float)
      (.longitude Std.Float)))

  (type FakeCompany (doc "A bundle of company fields.")
    (record
      (.name String)
      (.industry String)
      (.catch_phrase String)
      (.buzz_phrase String)))

  (type Profile (doc "A complete fake profile combining several modules.")
    (record
      (.person FakePerson)
      (.address FakeAddress)
      (.company FakeCompany)
      (.date String)
      (.uuid String)))

  (fn person (doc "Build a fake person record.") ((rng (at (local) Rng)))
    (returns FakePerson)
    (do
      (let first (Person.first_name rng))
      (let last (Person.last_name rng))
      (FakePerson
        .first_name first
        .last_name last
        .full_name (interpolate (hole first) " " (hole last))
        .job_title (Person.job_title rng)
        .age (Person.age rng)
        .gender (Person.gender rng)
        .email (Internet.email rng)
        .phone (Phone.number rng)
        .city (Location.city rng)
        .country (Location.country rng)
        .company (Company.company_name rng)
        .uuid (uuid rng))))

  (fn address (doc "Build a fake address record.") ((rng (at (local) Rng)))
    (returns FakeAddress)
    (FakeAddress
      .street (Location.street rng)
      .city (Location.city rng)
      .state (Location.state rng)
      .zip_code (Location.zip_code rng)
      .country (Location.country rng)
      .latitude (Location.latitude rng)
      .longitude (Location.longitude rng)))

  (fn company (doc "Build a fake company record.") ((rng (at (local) Rng)))
    (returns FakeCompany)
    (FakeCompany
      .name (Company.company_name rng)
      .industry (Company.industry rng)
      .catch_phrase (Company.catch_phrase rng)
      .buzz_phrase (Company.buzz_phrase rng)))

  (fn profile (doc "Build a complete fake profile record.")
    ((rng (at (local) Rng))) (returns Profile)
    (Profile
      .person (person rng)
      .address (address rng)
      .company (company rng)
      .date (Date.date rng)
      .uuid (uuid rng)))

  (test "aggregate records line up"
    (do
      (let rng (seed 101))
      (let p (profile rng))
      (#expect (> (Std.String.byte_len (.full_name (.person p))) 3))
      (#expect (> (Std.String.byte_len (.city (.address p))) 2))
      (#expect (> (Std.String.byte_len (.name (.company p))) 3))
      (#expect (== (Std.String.byte_len (.uuid p)) 36))))

  (test "qualified self reference works"
    (do
      (let a (::seed 3))
      (let b (::seed 3))
      (#expect (== (::next a) (::next b)))))

  (fn capitalize (doc "Uppercase the first character of a string.")
    ((text String)) (returns String)
    (if (== text "")
      ""
      (do
        (let chars (Std.String.chars text))
        (let first (Std.Char.to_string (Std.Array.at chars 0)))
        (let rest
          (Std.String.from_chars
            (Std.Array.slice chars (~from 1) (~to (Std.Array.len chars)))))
        (++ (Std.String.uppercase first) rest)))))
