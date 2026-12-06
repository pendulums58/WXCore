-- WX24-P2-009 デッドリー・ポータル
-- あなたのデッキの上からカードを３枚トラッシュに置いてもよい。その後、対戦相手のシグニを好きな数対象とし、ターン終了時まで、それらのパワーを合計であなたのトラッシュにあるカード１枚につき－1000する。この効果では1000単位でしか数字を割り振れない。
-- 《リコレクトアイコン》［４枚以上］追加であなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_MDECK,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then
      Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    end
    -- 트래시 장수만큼의 1000을 고른 시그니들에 나눈다(대상마다 1000 이상)
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()
    local ts=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,math.min(n,5),nil)
    local list={}
    for x in ts:Iter() do list[#list+1]=x end
    local left=n
    for i,x in ipairs(list) do
      local k=i==#list and left or Duel.AnnounceNumber(tp,1,left-(#list-i))
      left=left-k
      aux.AddPower(e,x,-1000*k)
    end
    if not recollect(tp,4) then return end
    local col=aux.CenterColor(tp)
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_TRASH,0,0,2,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
end
