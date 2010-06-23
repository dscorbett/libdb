#!/usr/bin/perl

#use Date::Calc;
use strict;
#use Unicode::Collate;
use warnings;

# TODO:
## display of names, augmented by authors, years, and so forth
## counting
## non-ANSI sorting order
## more filtering options
## non-core requirements:
### multiple sorting levels
### short story differentiation
### fancy ISO 8601 stuff
### fancy BCP 47 stuff
### consistency checking between authors' dates and their works'
### awards
### series order
### arbitrary notes and comments
### excessive field derivation
### character set stuff

my @stack;
my %buffer;
my %author;
my %book;
my %series;
my %xauthor;
my %xseries;
my $indent = 0;
my $sort = "";
my $warned = 0;
my %bcp47 = ("ang" => "Old English",
             "en"  => "English",
             "es"  => "Spanish",
             "fr"  => "French",
             "grc" => "Ancient Greek",
             "hbo" => "Ancient Hebrew",
             "he"  => "Hebrew",
             "it"  => "Italian",
             "nl"  => "Dutch",
             "oar" => "Ancient Aramaic",
             "sv"  => "Swedish",
            );
use constant LANGUAGE => "en";
use constant NOW => (localtime)[5] + 1900;

while (<DATA>) {
  chomp;
  my @field = split /\s*;\s*/, "$_!";
  $field[-1] =~ s/!$//;
  my ($type, $id) = (shift @field, shift @field);
  if ("A" eq uc $type) {
    if (exists $author{$id} && !exists $xauthor{$id}) {
      warn "Author $id has already been defined\n";
      next;
    }
    if (@field == 6) {
      $author{$id}{"prefix"}   = $field[0];
      $author{$id}{"prename"}  = $field[1];
      $author{$id}{"surname"}  = $field[2];
      $author{$id}{"suffix"}   = $field[3];
      $author{$id}{"birth"}    = $field[4];
      $author{$id}{"death"}    = $field[5];
      $author{$id}{"books"}    = "" unless (exists $author{$id}{"books"});
      $author{$id}{"series"}   = "" unless (exists $author{$id}{"series"});
      $author{$id}{"language"} = "" unless (exists $author{$id}{"language"});
      
      delete $xauthor{$id};
      warn "Author $id must have a surname\n" if ($author{$id}{"surname"} eq "");
      warn "Author ${id}'s birth year must be a number\n" if ($author{$id}{"birth"} !~ /^(UN|-?\d+)$/i);
      warn "Author ${id}'s death year must be a number\n" if ($author{$id}{"death"} !~ /^(UN|ND|-?\d+)$/i);
      if ($author{$id}{"birth"} =~ /^-?\d+$/) {
        warn "Author $id could not have been born in $author{$id}{'birth'}\n" if ($author{$id}{"birth"} > NOW);
        if ($author{$id}{"death"} =~ /^-?\d+$/) {
          my $span = $author{$id}{"death"} - $author{$id}{"birth"};
          if ($author{$id}{"death"} > NOW) {
            warn "Author $id cannot have died in $author{$id}{'death'}\n";
          } else {
            warn "Author $id died at $span?!\n" if ($span > 150);
          }
          warn "Author $id ($author{$id}{'birth'}-$author{$id}{'death'})'s death must follow his birth\n" if ($span < 0);
        } else {
          my $span = NOW - $author{$id}{"birth"};
          warn "Author $id is $span years old?!\n" if ($span > 150);
        }
      }
    } else {
      warn "Author $id has the wrong number of fields\n";
    }
  } elsif ("B" eq uc $type) {
    if (exists $book{$id}) {
      warn "Book $id has already been defined\n";
      next;
    }
    if (@field == 10) {
      $book{$id}{"article"}  = $field[0];
      $book{$id}{"title"}    = $field[1];
      $book{$id}{"author"}   = $field[2];
      $book{$id}{"series"}   = $field[3];
      $book{$id}{"year"}     = $field[4];
      $book{$id}{"language"} = $field[5];
      $book{$id}{"aka"}      = $field[6];
      $book{$id}{"read"}     = $field[7];
      $book{$id}{"begun"}    = $field[8];
      $book{$id}{"ended"}    = $field[9];
      
      warn "Book $id must have a title\n" if ($book{$id}{"title"} eq "");
      warn "Book $id must have an author\n" if ($book{$id}{"author"} eq "");
      warn "Book ${id}'s year must be a number\n" if ($book{$id}{"year"} !~ /^(UN|-?\d+)$/i);
      $book{$id}{"language"} = LANGUAGE if ($book{$id}{"language"} eq "");
      $book{$id}{"language"} = lc $book{$id}{"language"};
      warn "Book $id was originally in the unknown language $book{$id}{'language'}\n" unless (exists $bcp47{lc $book{$id}{'language'}});
      if ($book{$id}{"read"} ne "") {
        unless (uc $book{$id}{"begun"} eq "UN" && uc $book{$id}{"ended"} eq "UN") {
          warn "Book $id has an invalid starting date\n" if ($book{$id}{"begun"} !~ /^\d{4}-\d{2}-\d{2}$/);
          warn "Book $id has an invalid ending date\n" if ($book{$id}{"ended"} !~ /^\d{4}-\d{2}-\d{2}$/);
        }
      }
      unless (" $book{$id}{'author'} " =~ /\sUN\s/i) {
        foreach (split /\s+/, $book{$id}{"author"}) {
          $xauthor{$_} = 0 unless (exists $author{$_});
          add ("a", $_, "books", $id);
          add ("a", $_, "series", $book{$id}{"series"});
          add ("a", $_, "language", $book{$id}{"language"});
        }
      }
      unless ($book{$id}{"series"} eq "") {
        foreach (split /\s+/, $book{$id}{"series"}) {
          $xseries{$_} = 0 unless (exists $series{$_});
          add ("s", $_, "books", $id);
          add ("s", $_, "author", $book{$id}{"author"});
          add ("s", $_, "language", $book{$id}{"language"});
        }
      }
    } else {
      warn "Book $id has the wrong number of fields\n";
    }
  } elsif ("S" eq uc $type) {
    if (exists $series{$id} && !exists $xseries{$id}) {
      warn "Series $id has already been defined\n";
      next;
    }
    if (@field == 3) {
      $series{$id}{"article"}  = $field[0];
      $series{$id}{"title"}    = $field[1];
      $series{$id}{"aka"}      = $field[2];
      $series{$id}{"books"}    = "" unless (exists $series{$id}{"books"});
      $series{$id}{"author"}   = "" unless (exists $series{$id}{"author"});
      $series{$id}{"language"} = "" unless (exists $series{$id}{"language"});
      
      delete $xseries{$id};
      warn "Series $id must have a title\n" if ($series{$id}{"title"} eq "");
    } else {
      warn "Series $id has the wrong number of fields\n";
    }
  } elsif ($type ne "" && $type !~ /^#/) {
    warn "Unknown type " . uc $type . "\n";
  }
}

sub add {
  my ($type, $id, $key) = (lc shift, shift, shift);
  my @value = split /\s+/, shift;
  
  die "Type $type not recognized in &add\n" unless ($type =~ /^[abs]$/);
  my %full = ("a" => "author",
              "b" => "book",
              "s" => "series",
             );
  $type = $full{$type};
  
  eval <<EVAL
  \$${type}{\$id} = {} unless exists \$${type}{\$id};
  my \$old = exists \$${type}{\$id}{\$key} ? \" \$${type}{\$id}{\$key} \" : \"\";
  foreach my \$value (\@value) {
    \$${type}{\$id}{\$key} .= \" \$value\" if (\$old !~ / \$value /);
  }
EVAL
}

sub name {
  my ($type, $id, $name) = (lc shift, shift, "");
  if ($type eq "a") {
    $name = "$author{$id}{'prefix'} " unless ($author{$id}{"prefix"} eq "");
    $name .= "$author{$id}{'prename'} " unless ($author{$id}{"prename"} eq "");
    $name .= $author{$id}{"surname"};
    $name .= " $author{$id}{'suffix'}" unless ($author{$id}{"suffix"} eq "");
  } elsif ($type eq "b") {
    $name = "$book{$id}{'article'} " unless ($book{$id}{"article"} eq "");
    $name .= $book{$id}{"title"};
  } elsif ($type eq "s") {
    $name = "$series{$id}{'article'} " unless ($series{$id}{"article"} eq "");
    $name .= $series{$id}{"title"};
  } elsif ($type eq "l") {
    $name = exists $bcp47{$id} ? $bcp47{$id} : $id;
  } else {
    die "Type $type not recognized in &name\n";
  }
  return $name;
}

foreach (sort keys %xauthor) {
  warn "Author $_ was mentioned, but has no entry\n";
}
foreach (sort keys %xseries) {
  warn "Series $_ was mentioned, but has no entry\n";
}

foreach (sort keys %author) {
  if ($author{$_}{"books"} eq "") {
    warn "Author $_ has an entry, but has written no books\n";
    delete $author{$_};
  }
}
foreach (sort keys %series) {
  if ($series{$_}{"books"} eq "") {
    warn "Series $_ has an entry, but includes no books\n";
    delete $series{$_};
  }
}

print ">";
while (<>) {
  s/^\s*//;
  s/\s*$//;
  s/\s+/ /;
  next if (/^$/);
  /^(([ABQSabsq])(( (\S+?):((\S+)|"(.+)"(?= |$)))*))$/ and my $input = $1;
  unless (defined $input) {
    warn "Unrecognized syntax\n";
    next;
  }
  my $type = lc $2;
  my @args;
  if (defined $3) {
    @args = split / /, $3;
    shift @args;
  }
  
  my $concatenate = 0;
  for (my $_ = 0; $_ <= $#args; $_++) {
    if ($concatenate) {
      $args[$_ - 1] .= " $args[$_]";
      splice @args, $_, 1;
      $_--;
    }
    $concatenate = 1 if ($args[$_] =~ /^[^:]+:".*[^"]$/);
    $concatenate = 0 if ($args[$_] =~ /^[^:]+:.*"$/);
    $args[$_] = "$1$2" if ($args[$_] =~ /^([^:]+:)"(.+)"$/);
    if ((!$concatenate || $_ == $#args) && $args[$_] =~ /^sort:(.+)$/i) {
      $sort = lc $1;
#      print "Split off sort:$1\n";
      splice @args, $_, 1;
      $_--;
    }
  }
#  print "args: " . join "`", @args; print "\n";
  
  my %filter;
  foreach (@args) {
    my @arg = split /:/, $_, 2;
    exists $filter{$arg[0]} ? $filter{$arg[0]} .= " $arg[1]" : $filter{$arg[0]} = $arg[1];
  }
  
  $sort = "name" if ($sort eq "");
  
  if ($type eq "q") {
    die "\n";
  } elsif ($type eq "a") {
    authorlist (\%filter);
  } elsif ($type eq "b") {
    booklist (\%filter);
  } elsif ($type eq "s") {
    serieslist (\%filter);
  }
} continue {
  foreach (sort keys %buffer) {
    unless ($_ eq "") {
      my $o_ = $_;
      unless ($sort eq "name") {
        $buffer{$_} =~ s/\n/\n  /g;
        $_ =~ s/^.*?;(.+)$/$1/s;
        print "$_:\n  ";
      }
      print "$buffer{$o_}\n";
    }
  }
  %buffer = ();
  $sort = "";
  $warned = 0;
  print ">";
}

sub sortby {
  my ($type, $id, $sortby) = (lc shift, shift, "");
  if ($type eq "a") {
    $sortby = $author{$id}{"surname"};
    $sortby .= " $author{$id}{'prename'}" unless ($author{$id}{"prename"} eq "");
    $sortby .= " $author{$id}{'prefix'}" unless ($author{$id}{"prefix"} eq "");
    $sortby .= " $author{$id}{'suffix'}" unless ($author{$id}{"suffix"} eq "");
  } elsif ($type eq "b") {
    if ($sort eq "name") {
      $sortby = $book{$id}{"title"};
      $sortby .= " $book{$id}{'article'}" unless ($book{$id}{"article"} eq "");
    } elsif ($sort eq "year") {
      $sortby = $book{$id}{"year"};
    } elsif ($sort eq "author") {
      my $display = "";
      $sortby .= sortby ("a", $_) . "\n" and $display .= name ("a", $_) foreach (split / /, $book{$id}{"author"});
      $sortby = "$sortby;$display";
    } elsif ($sort eq "year") {
      $sortby = $book{$id}{"year"};
    } elsif ($sort eq "year") {
      $sortby = $book{$id}{"year"};
    } elsif ($sort eq "year") {
      $sortby = $book{$id}{"year"};
    } else {
      print "Unrecognized book-sorting order: $sort\n" unless ($warned);
      $warned = 1;
    }
  } elsif ($type eq "s") {
    $sortby = $series{$id}{"title"};
    $sortby .= " $series{$id}{'article'}" unless ($series{$id}{"article"} eq "");
  } else {
    die "Type $type not recognized in &sortby\n";
  }
  return $sortby;
}

sub authorlist {
  my $cond = "";
  if (defined $_[0]) {
    my %filter = %{(shift)};
    my @cond;
    foreach my $key (sort keys %filter) {
      if (lc $key eq "books") {
        push @cond, "\$author{\$id}{'books'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "series") {
        push @cond, "\$author{\$id}{'series'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "language") {
        push @cond, "\$author{\$id}{'language'} =~ /\\s*$filter{$key}\\s*/";
      } else {
        warn "Unrecognized key: $key\n";
        return;
      }
    }
    $cond = join " && ", @cond;
    $cond = "1" unless (length $cond);
  } else {
    $cond = "1";
  }
  foreach my $id (sort keys %author) {
    eval "author (\$id) if ($cond)";
  }
}

sub author {
  my $id = shift;
  unless (exists $author{$id}) {
    warn "Author $id doesn't exist\n";
    return;
  }
#  $buffer{sortby ("a", $id)} = name ("a", $id);
  $buffer{sortby ("a", $id)} = exists $buffer{sortby ("a", $id)} ? $buffer{sortby ("a", $id)} . "\n" . name ("a", $id) : name ("a", $id);
=pod
# HOW TO MAKE AN INDENTED, SORTED LIST WITHIN THE MAIN SORTED LIST
  push @stack, {%buffer};
  %buffer = ();
  $indent++;
  serieslist ({"author" => $id});
  my @list;
  push @list, $buffer{$_} foreach (sort keys %buffer);
  %buffer = ();
  %buffer = %{pop @stack};
  $buffer{sortby("a", $id)} = join "\n" . ind (), (name ("a", $id), @list);
  $indent--;
=cut
}

sub booklist {
  my $cond = "";
  if (defined $_[0]) {
    my %filter = %{(shift)};
    my @cond;
    foreach my $key (sort keys %filter) {
      if (lc $key eq "author") {
        push @cond, "\$book{\$id}{'author'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "series") {
        push @cond, "\$book{\$id}{'series'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "language") {
        push @cond, "\$book{\$id}{'language'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "read") {
        if ($filter{$key} =~ /^y(es)?$/i) {
          push @cond, "\$book{\$id}{'read'} ne ''";
        } elsif ($filter{$key} =~ /^no?$/i) {
          push @cond, "\$book{\$id}{'read'} eq ''";
        } else {
          warn "Unrecognized value for 'read': $filter{$key}\n";
          return;
        }
      } else {
        warn "Unrecognized key: $key\n";
        return;
      }
    }
    $cond = join " && ", @cond;
    $cond = "1" unless (length $cond);
  } else {
    $cond = "1";
  }
  foreach my $id (sort keys %book) {
    eval "book (\$id) if ($cond)";
  }
}

sub book {
  my $id = shift;
  unless (exists $book{$id}) {
    warn "Book $id doesn't exist\n";
    return;
  }
  $buffer{sortby ("b", $id)} = exists $buffer{sortby ("b", $id)} ? $buffer{sortby ("b", $id)} . "\n" . name ("b", $id) : name ("b", $id);
}

sub serieslist {
  my $cond = "";
  if (defined $_[0]) {
    my %filter = %{(shift)};
    my @cond;
    foreach my $key (sort keys %filter) {
      if (lc $key eq "author") {
        push @cond, "\$series{\$id}{'author'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "books") {
        push @cond, "\$series{\$id}{'books'} =~ /\\s*$filter{$key}\\s*/";
      } elsif (lc $key eq "language") {
        push @cond, "\$series{\$id}{'language'} =~ /\\s*$filter{$key}\\s*/";
      } else {
        warn "Unrecognized key: $key\n";
        return;
      }
    }
    $cond = join " && ", @cond;
    $cond = "1" unless (length $cond);
  } else {
    $cond = "1";
  }
  foreach my $id (sort keys %series) {
    eval "series (\$id) if ($cond)";
  }
}

sub series {
  my $id = shift;
  unless (exists $series{$id}) {
    warn "$id doesn't exist\n";
    return;
  }
  $buffer{sortby ("s", $id)} = exists $buffer{sortby ("s", $id)} ? $buffer{sortby ("s", $id)} . "\n" . name ("s", $id) : name ("s", $id);
}

sub ind {
  return "  " x $indent;
}

__DATA__
A;asimov_isaac;;Isaac;Asimov;;1920;1992
A;doyle_arthur_conan;Sir;Arthur Conan;Doyle;;1859;1930
B;doyle_lost_world;The;Lost World;doyle_arthur_conan;;1910;en;; ;UN;Un
B;asimov_robbie;;Robbie;asimov_isaac;asimov_robot asimov_extended_foundation;1940;oar;Strange Playfellow;`;UN;UN
B;asimov_sally;;Sally;asimov_isaac;asimov_robot;1953;en;;`;UN;UN
B;asimov_runaround;;Runaround;asimov_isaac;asimov_robot asimov_extended_foundation;1942;en;;`;UN;UN
S;asimov_extended_foundation;The;Extended Foundation Series;
S;asimov_robot;The;Robot Series;
#S;asimov_empire;The;Empire Series;
#S;asimov_foundation;The;Foundation Series;