import Foundation

/// English words that are ordinary words when they start a dictated phrase. A word that
/// is also a common name, place, or product is left out ("will", "mark", "may", "nice",
/// "reading", "target"), so an unknown or ambiguous word counts as a name.
nonisolated enum CommonWords {
    /// `word` is lowercase with straight apostrophes. `beforeCapital` is whether a
    /// capitalized word follows it directly, which makes a describing word part of a
    /// name ("New York", "First Street") but says nothing about the others ("with Sarah").
    static func contains(_ word: String, beforeCapital: Bool) -> Bool {
        // "Follow-up", "well-known", "and/or": the first part decides.
        let head = word.prefix { !"-–—/".contains($0) }
        if head.hasSuffix("n't") || isAdverb(head) { return true }
        let parts = head.split(separator: "'", maxSplits: 1, omittingEmptySubsequences: false)
        guard let base = parts.first.map(String.init),
              parts.count == 1 || ["s", "re", "ve", "ll", "d"].contains(parts[1]) else { return false }
        return plain.contains(base) || (!beforeCapital && describing.contains(base))
    }

    /// Endings that only adverbs have. Plain "-ly" also ends names (Emily, Kelly, Sicily,
    /// Beverly), as do "-ally" (Connally) and a short "-ently" (Brently).
    private static func isAdverb(_ word: Substring) -> Bool {
        word.count >= 8 && [
            "ously", "ively", "fully", "lessly", "ingly", "ically", "ately", "ently", "antly", "edly", "ably", "ibly",
        ].contains { word.hasSuffix($0) }
    }

    /// Words that keep their ordinary meaning before a name.
    private static let plain = words("""
        a an the this that these those some any each every either neither both all most many much few several \
        another other others such no not none more less enough plenty lots half \
        he she it we you they me him her us them my your his its our their mine yours hers ours theirs \
        myself yourself himself herself itself ourselves yourselves themselves \
        someone somebody something somewhere anyone anybody anything anywhere everyone everybody everything everywhere \
        nobody nothing nowhere people folks whoever whatever whichever \
        and or but nor so yet because cause although though unless until till while whereas if whether since than as plus \
        aboard about above across after against ahead along alongside amid among around aside at away back before behind \
        below beneath beside besides between beyond by concerning considering despite down during except excluding \
        following for from in including inside instead into like minus near nearby of off on onto opposite out outside \
        over past per regarding round through throughout to together toward towards underneath under unlike up upon \
        versus via with within without \
        who whom whose what which when where why how whenever wherever however \
        am is are was were be been being do does did doing done has have had having can could should would might must ought \
        cannot gonna gotta wanna kinda sorta lemme gimme dunno \
        again ago almost alone already also altogether always anymore anyway anyways apart backward backwards barely \
        else elsewhere especially even ever exactly far finally forever formerly forward forwards further furthermore \
        generally gently hardly hence here hereby herein honestly indeed initially just last later largely lately \
        likewise literally locally luckily mainly maybe meanwhile merely monthly moreover mostly namely nearly \
        nevertheless never next nonetheless normally now nowadays occasionally often once online only openly originally \
        otherwise overall overnight partly perhaps personally physically possibly presently previously primarily \
        probably promptly purely quarterly quickly quietly quite rarely rather readily really recently regardless \
        roughly sadly seldom shortly similarly simply simultaneously slightly slowly smoothly softly solely someday \
        somehow sometime sometimes somewhat soon specially still straight strictly strongly suddenly supposedly surely \
        then thence there thereafter thereby therefore therein thoroughly thus tightly today tomorrow tonight too \
        totally truly twice typically ultimately usually vastly very virtually weekly well whereby widely yearly \
        yesterday accidentally actually additionally annually badly basically briefly broadly casually certainly \
        chiefly clearly closely commonly completely constantly conversely correctly daily deeply directly early \
        easily emotionally entirely equally essentially eventually evenly exclusively extremely fairly firmly firstly \
        formally freely frequently fully gradually greatly happily heavily highly ideally immediately \
        incidentally individually informally instantly intentionally internally externally lastly late legally \
        lightly loosely manually mentally mutually naturally neatly newly nicely nightly officially oddly \
        optionally partially perfectly plainly politely poorly potentially practically precisely privately \
        professionally properly publicly randomly realistically safely secondly separately severely sharply \
        significantly socially tentatively technically temporarily thirdly traditionally unfortunately \
        unexpectedly unusually verbally visually abroad afterward afterwards downstairs upstairs downtown indoors outdoors \
        oh ah um uh hmm er yeah yes yep yup nope nah ok okay alright hey hi hello please thank thanks sorry sure right \
        let lets get gets getting got go goes going gone give gives giving gave given make makes making made \
        take takes taking took taken put puts putting keep keeps keeping kept see sees seeing seen \
        come comes coming came leave leaves leaving left want wants wanting wanted need needs needing needed \
        know knows knowing knew known think thinks thinking thought believe believes believing believed \
        feel feels feeling felt try tries trying tried use uses using used find finds finding found \
        say says saying said tell tells telling told ask asks asking asked talk talks talking talked \
        speak speaks speaking spoke call calls calling called text texting texted email emailing emailed \
        send sends sending sent bring brings bringing brought buy buys buying bought pay pays paying paid \
        show shows showing showed shown look looks looking looked listen listens listening listened \
        hear hears hearing heard start starts starting started stop stops stopping stopped begin begins beginning began \
        finish finishes finishing finished continue continues continuing continued wait waits waiting waited \
        stay stays staying stayed remain remains remaining remained become becomes becoming became \
        happen happens happening happened seem seems seeming seemed appear appears appearing appeared \
        help helps helping helped work works working worked run runs running ran walk walks walking walked \
        move moves moving moved turn turns turning turned hold holds holding held meet meets meeting \
        add adds adding added remove removes removing removed delete deletes deleting deleted \
        change changes changing changed update updates updating updated fix fixes fixing fixed \
        check checks checking checked create creates creating created build builds built \
        write writes writing wrote written read reads type types typing typed copy copies copying copied \
        choose chooses choosing chose chosen pick picks picking picked decide decides deciding decided \
        remember remembers remembering remembered remind reminds reminding reminded forget forgets forgetting forgot \
        explain explains explaining explained describe describes describing described mention mentions mentioning mentioned \
        include includes included follow follows followed allow allows allowing allowed avoid avoids avoiding avoided \
        eat eats eating ate drink drinks drinking drank sleep sleeps sleeping slept \
        schedule schedules scheduling scheduled cancel cancels canceling canceled \
        save saving saved play playing played win winning won lose losing lost learn learning learned ride riding rode visit visiting \
        live living lived enjoy enjoying enjoyed share sharing shared post posting posted order ordering ordered join joining joined \
        figure figuring figured handle handling handled plan planning planned practice practicing push pushing pushed pull pulling pulled \
        cut cutting click clicking clicked tap tapping press pressing select selecting selected set setting sit sitting sat stand standing \
        throw throwing grab grabbing worry worrying imagine consider test testing tested review reviewing reviewed reply replying replied \
        respond responding confirm confirming confirmed prepare preparing prepared cover covering carry carrying catch catching break breaking broke \
        apply applying agree agreed accept accepting adjust adjusting arrive arriving arrived attend attending compare comparing connect connecting \
        discuss discussing discussed draw drawing drop dropping dropped enter entering expect expecting expected explore exploring fill filling \
        guess guessing improve improving increase increasing reduce reducing install installing installed invite inviting invited manage managing \
        notice noticed offer offering offered organize organizing pass passing passed print printing provide providing receive receiving received \
        record recording recorded repeat repeating replace replacing replaced report reporting reported request requesting requested \
        require requires required return returning returned search searching searched solve solving sort sorting spend spending spent \
        submit submitting submitted suggest suggesting suggested support supporting switch switching switched teach teaching track tracking \
        verify verifying wear wearing opening opened closing hoping hoped plans \
        stuff kind part bunch couple dinner lunch breakfast coffee food groceries details information \
        assuming based compared depending due according provided supposed
        """)

    /// Words that describe or count what follows, so they also start names.
    private static let describing = words("""
        one two three four five six seven eight nine ten eleven twelve twenty thirty forty fifty hundred thousand million \
        first second third fourth fifth final single double triple extra main whole full empty entire \
        new newer newest old older oldest good better best bad worse worst great greater greatest fine \
        big bigger biggest small smaller smallest little large larger largest huge tiny tall taller short shorter longer longest \
        high higher highest low lower lowest deep deeper wide wider narrow thick thin \
        fast faster fastest quick quicker slow slower earlier earliest latest sooner farther closer closest \
        hot hotter cold colder warm warmer cool cooler wet dry fresh clean dirty soft hard harder hardest \
        easy easier easiest simple simpler complex difficult light lighter dark darker heavy heavier bright loud quiet \
        red blue yellow purple same different similar certain various particular specific general special \
        important necessary possible impossible likely unlikely available ready busy free cheap cheaper expensive \
        happy happier sad glad tired hungry sick afraid careful safe safer dangerous wrong correct true false real \
        interesting boring funny strange weird beautiful pretty lovely awesome amazing perfect terrible horrible \
        useful useless helpful usual normal common rare open closed public private personal temporary permanent \
        additional alternative multiple numerous countless least
        """)

    private static func words(_ list: String) -> Set<String> {
        Set(list.split(separator: " ").map(String.init))
    }
}
