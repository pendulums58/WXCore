-- WX25-P3-001 ホワイト・ディストラクト
-- あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。【ルリグバリア】１つを得る。
-- 《リコレクトアイコン》［４枚以上］その後、追加でエクシード３を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。このターンと次のターンの間、対戦相手はそれと同じ名前のシグニを新たに場に出せない。（すでに場にあるシグニはこの効果の影響を受けない）
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local a=Duel.SelectCards(tp,g,0,1)
      if a:GetCount()>0 then Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    Duel.GainBarrier(tp,1,1)
    -- 엑시드는 위를 처리한 뒤에 정한다(FAQ 1)
    if not recollect(tp,4) or not aux.PayExceed(tp,3) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if not tc then return end
    local code=tc:GetCode()
    Duel.SendToHand(tc,REASON_EFFECT)
    -- [まで] このターンと次のターンの間. 패로 돌아가지 않았어도 같은 이름은 새로 낼 수 없다(FAQ 2)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_PLAY)
    e1:SetTargetRange(0,aux.LOCATION_NONFIELD)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:IsCardName(code) end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
