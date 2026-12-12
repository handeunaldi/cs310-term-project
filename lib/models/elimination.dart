import 'place.dart';

// The rounds of Pick Your Spots. Liked places go on to the next round, until
// one place is left or the user stops early.
class Elimination {
  Elimination(this._places);

  List<Place> _places; // the cards of this round
  List<Place> _liked = [];
  int _round = 1;
  int _index = 0;

  int get round => _round;
  int get seen => _index;
  int get total => _places.length;
  bool get isRoundOver => _index >= _places.length;
  Place get current => _places[_index];

  // Places still in the game. After round 1 the cards that were not shown yet
  // count too, because they were liked in the round before.
  List<Place> get remaining {
    final places = [..._liked];
    if (_round > 1) {
      for (int i = _index; i < _places.length; i++) {
        places.add(_places[i]);
      }
    }
    return places;
  }

  void like() {
    _liked.add(current);
    _index++;
  }

  void skip() {
    _index++;
  }

  void startNextRound() {
    _places = _liked;
    _liked = [];
    _index = 0;
    _round++;
  }
}
