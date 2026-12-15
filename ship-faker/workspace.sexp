(author "dblink")
(why "Initialize Ship workspace")

(mount Std)

(open Std.Workspace)

(add
  (fn workspace () (returns Unit) (effects Graph)
    (do
      (let _ship_faker
        (app
          (PackageName "ship-faker")
          (~source (PackageSource.HandWritten (RelDir "apps/ship-faker")))))
      (let faker_lib
        (library
          (PackageName "Faker")
          (~source (LibrarySource.HandWritten (RelDir "libs/faker")))))
      (let _faker_demo
        (app
          (PackageName "faker-demo")
          (~source (PackageSource.HandWritten (RelDir "apps/faker-demo")))
          (~mounts [faker_lib])))
      (protect (~branch Branch.Any) (~policy BranchPolicy.scratch))
      (protect
        (~branch (Branch.Exact BranchName.live))
        (~policy BranchPolicy.permissive))
      ())))
