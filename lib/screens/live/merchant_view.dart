import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../game/game_session.dart';
import '../../game/live/merchant.dart';
import '../../l10n/l10n.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';
import 'live_common.dart';

String cardEmoji(int i) => MerchantGame.cards[i % MerchantGame.cards.length];

class MerchantView extends StatefulWidget {
  const MerchantView(this.s, {super.key});

  final GameSession s;

  @override
  State<MerchantView> createState() => _MerchantViewState();
}

class _MerchantViewState extends State<MerchantView> {
  int _bid = 0;
  int _lot = -1;

  GameSession get s => widget.s;

  @override
  Widget build(BuildContext context) {
    final st = s.st;
    final me = s.myId ?? '';
    final coinsOf = mapOf(st['coins']);
    final hands = mapOf(st['hands']);
    final myCoins = intOf(coinsOf[me]);
    final myHand = [for (final c in listOf(hands[me])) intOf(c)];
    final lot = intOf(st['lot']);
    if (lot != _lot) {
      _lot = lot;
      _bid = min(_bid, myCoins);
    }

    final strip = LivePlayers(
      s: s,
      label: (id) => '${coins(intOf(coinsOf[id]))} · ${listOf(hands[id]).length}🃏',
      ring: (id) => s.step == 'bid' && strsOf(st['bidders']).contains(id),
    );

    switch (s.step) {
      case 'bid':
      case 'sold':
        return _auction(st, me, myCoins, myHand, strip);
      case 'draw':
        return _draw(st, me, myHand, strip);
      case 'reveal':
        return _reveal(st, strip);
      case 'end':
        return LiveFrame(
          s: s,
          title: tr.merchantEnd,
          child: LiveResults(s: s, detail: (id) => coins(intOf(coinsOf[id]))),
        );
    }
    return const SizedBox.shrink();
  }

  Widget _bigCard(int card, {double size = 90}) => Container(
        width: size * 1.1,
        height: size * 1.5,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Q.yellow, width: 3),
          boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 6))],
        ),
        alignment: Alignment.center,
        child: Text(cardEmoji(card), style: TextStyle(fontSize: size * 0.6)),
      );

  Widget _auction(Map<String, dynamic> st, String me, int myCoins, List<int> myHand, Widget strip) {
    final card = intOf(st['card']);
    final myBid = intOrNull(s.mine['bid']);
    final sale = mapOf(st['sale']);
    final sold = s.step == 'sold';
    final title = sold
        ? (sale['by'] == null ? tr.merchantUnsold : tr.merchantSold(s.nameOf(sale['by'] as String?), coins(intOf(sale['price']))))
        : (myBid == null ? tr.merchantBid : tr.merchantBidSent(coins(myBid)));
    return LiveFrame(
      s: s,
      title: title,
      subtitle: tr.merchantLot('${intOf(st['lot']) + 1}', '${st['lots']}', coins(intOf(st['pot']))),
      bottom: !sold && myBid == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _step(-10, myCoins),
                    _step(-1, myCoins),
                    Expanded(
                      child: Text(coins(_bid), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Q.yellow)),
                    ),
                    _step(1, myCoins),
                    _step(10, myCoins),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: LiveButton(label: tr.merchantPass, color: Q.card, foreground: Colors.white, onTap: () => s.act({'bid': 0}))),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: LiveButton(label: tr.merchantOffer(coins(_bid)), onTap: _bid > 0 ? () => s.act({'bid': _bid}) : null)),
                  ],
                ),
              ],
            )
          : null,
      child: Column(
        children: [
          const Spacer(),
          _bigCard(card),
          const SizedBox(height: 12),
          Text(tr.merchantYouHave(coins(myCoins)), style: const TextStyle(color: Q.textDim)),
          if (myHand.isNotEmpty) Text(myHand.map(cardEmoji).join(' '), style: const TextStyle(fontSize: 22)),
          const Spacer(),
          strip,
        ],
      ),
    );
  }

  Widget _step(int d, int max) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          width: 52,
          child: ChunkyButton(
            height: 44,
            color: Q.cardStrong,
            foreground: Colors.white,
            onTap: () => setState(() => _bid = (_bid + d).clamp(0, max)),
            child: Text(d > 0 ? '+$d' : '$d', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      );

  Widget _draw(Map<String, dynamic> st, String me, List<int> myHand, Widget strip) {
    final drawn = [for (final c in listOf(st['drawn'])) intOf(c)];
    final price = intOf(st['price']);
    final values = [for (final v in listOf(st['values'])) intOf(v)];
    final sale = mapOf(st['sale']);
    return LiveFrame(
      s: s,
      title: drawn.isEmpty ? tr.merchantDrawStart : tr.merchantDrawn(cardEmoji(drawn.last)),
      subtitle: tr.merchantPrizes(values.map(coins).join(' · ')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (drawn.isNotEmpty)
            Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(drawn.length),
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutBack,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                child: _bigCard(drawn.last, size: 70),
              ),
            ),
          const SizedBox(height: 6),
          Text(drawn.reversed.skip(1).map(cardEmoji).join(' '), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Q.textDim)),
          if (sale['bank'] == true)
            Text(tr.merchantBankSale(s.nameOf(sale['by'] as String?), cardEmoji(intOf(sale['card'])), coins(intOf(sale['price']))),
                textAlign: TextAlign.center, style: const TextStyle(color: Q.yellow)),
          const SizedBox(height: 10),
          Text(myHand.isEmpty ? tr.merchantNoCards : tr.merchantSellHint(coins(price)), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in myHand)
                    GestureDetector(
                      onLongPress: () => s.act({'sell': c}),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _bigCard(c, size: 50),
                          const SizedBox(height: 4),
                          Text(tr.merchantSell, style: const TextStyle(fontSize: 11, color: Q.textDim)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          strip,
        ],
      ),
    );
  }

  Widget _reveal(Map<String, dynamic> st, Widget strip) {
    final revealed = [for (final c in listOf(st['revealed'])) intOf(c)];
    final values = [for (final v in listOf(st['values'])) intOf(v)];
    final winners = mapOf(st['winners']);
    return LiveFrame(
      s: s,
      title: tr.merchantReveal,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                for (final (i, c) in revealed.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      color: i == revealed.length - 1 ? Q.cardStrong : Q.card,
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          _bigCard(c, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              winners['$i'] == null ? tr.merchantNobody : tr.merchantWins(s.nameOf(winners['$i'] as String?)),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(coins(i < values.length ? values[i] : 0), style: const TextStyle(fontSize: 18, color: Q.yellow)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          strip,
        ],
      ),
    );
  }
}
