-- WX25-CP1-003 ニンジン作戦の後に
-- カードを３枚引く。その後、対戦相手のシグニ１体を対象とし、あなたの手札から＜ブルアカ＞のカードを好きな枚数公開する。ターン終了時まで、それのパワーをこの方法で公開したカード１枚につき－3000する。
-- 《リコレクトアイコン》［４枚以上］追加で対戦相手のすべてのシグニを凍結し、次の対戦相手のターン終了時まで、それらのシグニは「【常】：このシグニがエナゾーンに置かれる場合、代わりにデッキの一番下に置かれる。」を得る。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then
      local n=aux.RevealFromHand(tp,ba):GetCount()
      if n>0 and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-3000*n) end  -- [まで] ターン終了時まで
    end
    if not recollect(tp,4) then return end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    for x in g:Iter() do Duel.Freeze(x) end
    -- [まで] 次の対戦相手のターン終了時まで. 바니시·룰 바니시로 에나에 갈 때도(FAQ 2). 【シュート】와 겹치면 바니시되는 쪽이 고른다(FAQ 3)
    for x in g:Iter() do
      if x:IsLocation(LOCATION_SIGNI) then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetDescription(aux.Stringid(id,0))
        e1:SetCode(EFFECT_MOVE_REDIRECT)
        e1:SetValue(function(e2,y,from,to) if to==LOCATION_ENA then return LOCATION_MDECK,true end end)
        e1:SetReset(RESET_PHASE+PHASE_END,2)
        x:GrantEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e1)
end
