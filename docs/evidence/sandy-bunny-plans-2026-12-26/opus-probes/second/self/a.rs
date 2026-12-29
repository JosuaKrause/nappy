trait LiveEvent { fn age(&self) -> f64; fn leave(&mut self); }
trait Behaviour { fn step(&mut self, e: &mut dyn LiveEvent); }
struct Instance { age: f64, behaviours: Vec<Box<dyn Behaviour>> }
impl LiveEvent for Instance { fn age(&self) -> f64 { self.age } fn leave(&mut self) { self.age = -1.0 } }
impl Instance { fn step(&mut self) { for b in self.behaviours.iter_mut() { b.step(self) } } }
fn main() {}
