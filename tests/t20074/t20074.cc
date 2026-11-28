namespace clanguml::t20074 {

template <typename T> class P { };

class Sequence {
public:
    int processAll();

private:
    int count();
};

int Sequence::count() { return 3; }

int Sequence::processAll() { return count() + 1; }

} // namespace clanguml::t20074