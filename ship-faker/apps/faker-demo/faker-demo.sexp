(author "dblink")
(why "Demo the Faker library")

(mount Std)
(mount Faker)

(add
  (module App
    (fn (program) main (doc "Entry point.") ((_args (Std.Array String)))
      (returns Std.Exit) (effects Std.Console.Service) (errors)
      (do
        (let rng (Faker.seed 42))
        (let data (Faker.profile rng))
        (let book (Faker.Book.title rng))
        (let author (Faker.Book.author rng))
        (let car (Faker.Vehicle.vehicle rng))
        (let color (Faker.Color.hex rng))
        (let money (Faker.Finance.amount rng))
        (let currency (Faker.Finance.currency rng))
        (Std.Console.Service.print "Faker for Ship -- seed 42")
        (Std.Console.Service.print "----------------------------------------")
        (Std.Console.Service.print
          (interpolate
            "person:  "
            (hole (.full_name (.person data)))
            " / "
            (hole (.job_title (.person data)))))
        (Std.Console.Service.print
          (interpolate "email:   " (hole (.email (.person data)))))
        (Std.Console.Service.print
          (interpolate "phone:   " (hole (.phone (.person data)))))
        (Std.Console.Service.print
          (interpolate
            "address: "
            (hole (.street (.address data)))
            ", "
            (hole (.city (.address data)))
            ", "
            (hole (.country (.address data)))))
        (Std.Console.Service.print
          (interpolate
            "company: "
            (hole (.name (.company data)))
            " -- "
            (hole (.catch_phrase (.company data)))))
        (Std.Console.Service.print
          (interpolate "book:    " (hole book) " by " (hole author)))
        (Std.Console.Service.print (interpolate "vehicle: " (hole car)))
        (Std.Console.Service.print (interpolate "color:   " (hole color)))
        (Std.Console.Service.print
          (interpolate "finance: " (hole currency) " " (hole money)))
        (Std.Console.Service.print
          (interpolate "uuid:    " (hole (.uuid data))))
        (Std.Console.Service.print "----------------------------------------")
        (Std.Console.Service.print
          (interpolate
            "lorem:   "
            (hole (Faker.Lorem.paragraph rng (~sentence_count 2)))))
        Std.Exit.Success))))
